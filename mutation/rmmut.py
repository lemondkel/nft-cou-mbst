#!/usr/bin/env python3
"""rmmut: 권리관리(C/O/U) 전용 변이 연산자로 Solidity 1차 변이체를 만든다.

사용: python3 rmmut.py <원본.sol> <출력 폴더>
출력: <출력 폴더>/Mnnn.sol (변이체), <출력 폴더>/mutants.csv (목록)

전제: 원본은 forge fmt 양식(한 줄에 한 문장)이다. 한 변이체는 한 위치에 한 연산자만 적용한다.
연산자 정의는 README.md 의 표와 같다.
"""
import csv, re, sys
from pathlib import Path

AUTH = r"msg\.sender|tx\.origin"

def func_of(lines, i):
    for j in range(i, -1, -1):
        m = re.match(r"\s*(function|modifier|constructor)\s*(\w*)", lines[j])
        if m:
            return m.group(2) or m.group(1)
    return "-"

def prev_code(lines, i):
    for j in range(i - 1, -1, -1):
        s = lines[j].strip()
        if s and not s.startswith("//"):
            return s
    return ""

def split_args(s):
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch in "([":
            depth += 1
        elif ch in ")]":
            depth -= 1
        if ch == "," and depth == 0:
            out.append(cur.strip()); cur = ""
        else:
            cur += ch
    out.append(cur.strip())
    return out

def mutate(lines):
    """(연산자, 줄 번호(0부터), 새 줄 또는 None(삭제)) 를 낸다."""
    in_body = False
    for i, raw in enumerate(lines):
        s = raw.strip()
        ind = raw[: len(raw) - len(raw.lstrip())]
        if s.startswith("//") or s.startswith("///") or not s:
            continue
        guard = re.match(r"(?:\}\s*else\s+)?if \((.*)\) revert \w+\(.*\);$", s)
        cond_open = re.match(r"(\}\s*else\s+)?if \((.*)\) \{$", s)
        cond = guard.group(1) if guard else (cond_open.group(2) if cond_open else None)
        is_auth = bool(cond and re.search(AUTH, cond))

        # --- 한 줄 가드: if (...) revert E();
        if guard and not s.startswith("}"):
            if is_auth:
                yield "AGD", i, None                       # 인가 가드 삭제
            else:
                yield "IVD", i, None                       # 입력·상태 검증 삭제
                parts = re.split(r"\s*\|\|\s*", cond)
                if len(parts) > 1:                          # 검증 조건 일부 삭제
                    for k in range(len(parts)):
                        rest = " || ".join(p for n, p in enumerate(parts) if n != k)
                        yield "IVD", i, ind + s.replace(cond, rest)

        # --- 블록 안에 홀로 있는 revert
        if re.match(r"revert \w+\(.*\);$", s):
            p = prev_code(lines, i)
            if re.match(r"(\}\s*else\s+)?if \(", p):
                yield "AGD", i, None
            else:
                yield "PRD", i, None                       # 금지 해제

        # --- 수식어(modifier) 호출 삭제: onlyX(...)
        for m in re.finditer(r"\s+(only\w+\([^()]*\))", raw):
            if re.search(r"\bfunction\b", raw) or func_header_continues(lines, i):
                yield "AGD", i, raw.replace(m.group(0), "", 1).rstrip() if not raw.strip() == m.group(1) else None

        # --- 인가 주체 치환
        if cond is not None and is_auth:
            if "msg.sender" in cond:
                yield "ASR", i, raw.replace("msg.sender", "tx.origin")
            for a, b in re.findall(r"(msg\.sender) [!=]= ([\w\[\]\.]+)", cond):
                for alt in principals(lines, i, b):
                    yield "ASR", i, raw.replace(f"{a} != {b}", f"{a} != {alt}", 1).replace(f"{a} == {b}", f"{a} == {alt}", 1)
            # --- 인가 조건 약화·반전
            if "&&" in cond:
                yield "ACW", i, raw.replace("&&", "||")
            if "||" in cond:
                yield "ACW", i, raw.replace("||", "&&")
            for m in re.finditer(r"(msg\.sender|tx\.origin) != ", raw):
                yield "ACW", i, raw[: m.start()] + m.group(1) + " == " + raw[m.end():]

        # --- 만료 경계 이동 / 만료 검사 삭제
        if "block.timestamp" in s:
            for a, b in ((" < ", " <= "), (" <= ", " < "), (" > ", " >= "), (" >= ", " > ")):
                if re.search(r"block\.timestamp" + re.escape(a) + r"|" + re.escape(a) + r"block\.timestamp", s):
                    yield "EBS", i, raw.replace(a, b, 1)
            t = re.match(r"return (.+?) \? (.+?) : (.+);$", s)
            if t and "block.timestamp" in t.group(1):
                yield "EXD", i, f"{ind}return {t.group(2)};"

        # --- 잔존 정리 삭제 / 정리 조건 변경
        if re.match(r"delete \w+\[.*\];$", s):
            yield "RCD", i, None
        if cond_open and not is_auth and i + 1 < len(lines) and any(
            re.match(r"\s*delete ", lines[k]) for k in range(i + 1, min(i + 4, len(lines)))
        ):
            if "&&" in cond:
                yield "RCD", i, raw.replace("&&", "||")
            for m in re.finditer(r" != ", cond):
                yield "RCD", i, raw.replace(cond, cond[: m.start()] + " == " + cond[m.end():])

        # --- 상태 기록 삭제
        if re.match(r"_\w+\[[^\]]+\] = .+;$", s):
            yield "SWD", i, None

        # --- 존재 검사 삭제
        if re.match(r"_requireOwned\(\w+\);$", s):
            yield "IVD", i, None

        # --- 이력 이벤트 삭제 / 인자 교체
        e = re.match(r"emit (\w+)\((.*)\);$", s)
        if e:
            yield "HED", i, None
            args = split_args(e.group(2))
            for a in range(1, len(args)):
                for b in range(a + 1, len(args)):
                    if args[a] != args[b]:
                        sw = args[:]
                        sw[a], sw[b] = sw[b], sw[a]
                        yield "HEA", i, f"{ind}emit {e.group(1)}({', '.join(sw)});"
            # 새 값 대신 저장된 이전 값 기록(기록 문장이 바로 앞에 있으면 순서를 바꾼다)
            p = prev_code(lines, i)
            w = re.match(r"(_\w+\[[^\]]+\]) = (\w+);$", p)
            if w and w.group(2) in args:
                yield "HEA_STALE", i, None

def func_header_continues(lines, i):
    # 여러 줄에 걸친 함수 머리(수식어가 다음 줄에 오는 경우)
    for j in range(i, max(i - 4, -1), -1):
        if re.search(r"\bfunction\b", lines[j]):
            return "{" not in "".join(lines[j:i])
    return False

def principals(lines, i, current):
    """같은 함수 안에서 비교 대상이 될 수 있는 다른 권리 주체."""
    start = i
    while start > 0 and not re.match(r"\s*(function|modifier)\b", lines[start]):
        start -= 1
    body = "".join(lines[start : i + 1])
    cands = []
    for c in ("owner", "_copyright[tokenId]", "active", "_users[tokenId].user"):
        if c == current:
            continue
        if c in ("owner", "active") and not re.search(r"address " + c + r"\b", body):
            continue
        cands.append(c)
    return cands

def main(src, outdir):
    src, outdir = Path(src), Path(outdir)
    outdir.mkdir(parents=True, exist_ok=True)
    lines = src.read_text(encoding="utf-8").splitlines(keepends=True)
    seen, rows = {"".join(lines)}, []
    for op, i, new in mutate(lines):
        out = lines[:]
        if op == "HEA_STALE":           # emit 를 기록 문장 앞으로 옮기고 인자를 저장값으로 바꾼다
            op = "HEA"
            j = i - 1
            while not out[j].strip():
                j -= 1
            w = re.match(r"\s*(_\w+\[[^\]]+\]) = (\w+);", out[j])
            stale = re.sub(r"\b" + w.group(2) + r"\b(?=[,)])", w.group(1), out[i])
            out[i] = out[j]
            out[j] = stale
            new_txt = stale.strip() + " (기록 전 값)"
        elif new is None:
            out[i] = ""
            new_txt = "(삭제)"
        else:
            out[i] = new if new.endswith("\n") else new + "\n"
            new_txt = new.strip()
        text = "".join(out)
        if text in seen:
            continue
        seen.add(text)
        mid = f"M{len(rows) + 1:03d}"
        (outdir / f"{mid}.sol").write_text(text, encoding="utf-8")
        rows.append([mid, op, func_of(lines, i), i + 1, lines[i].strip(), new_txt])
    with open(outdir / "mutants.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f)
        w.writerow(["id", "operator", "function", "line", "original", "mutated"])
        w.writerows(rows)
    print(f"{len(rows)} mutants -> {outdir}")

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
