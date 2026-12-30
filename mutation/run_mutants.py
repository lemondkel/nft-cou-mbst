#!/usr/bin/env python3
"""변이체마다 명세 테스트를 돌려 검출(killed) 여부를 기록한다.

사용: python3 run_mutants.py <프로젝트 사본> <대상 상대경로> <변이체 폴더> <테스트 컨트랙트> <결과 폴더>
 예 : python3 run_mutants.py work src/COURightsV2.sol mutants_V2 V2Spec results_V2
환경변수: FORGE(기본 forge), SOLC(지정하면 --use 로 넘긴다), ONLY(다시 돌릴 변이체 ID 목록)

주의: <프로젝트 사본>의 대상 파일을 변이체로 바꿔 가며 실행하므로 반드시 사본에서 돌린다.
      끝나면 원본으로 되돌린다. 무작위 요소는 없다.
"""
import csv, json, os, re, shutil, subprocess, sys
from pathlib import Path

proj, target, mdir, suite, outdir = sys.argv[1:6]
proj, mdir, outdir = Path(proj).resolve(), Path(mdir), Path(outdir)
outdir.mkdir(parents=True, exist_ok=True)
FORGE = os.environ.get("FORGE", "forge")
USE = ["--use", os.environ["SOLC"]] if os.environ.get("SOLC") else []
tfile = proj / target
orig = tfile.read_text(encoding="utf-8")
cname = Path(target).stem

def run():
    p = subprocess.run([FORGE, "test", "--offline", *USE, "--match-contract", suite, "--json"],
                       cwd=proj, capture_output=True, text=True)
    try:
        data = json.loads(p.stdout[p.stdout.index("{"):])
    except ValueError:
        return None, (p.stderr or p.stdout)
    res = {}
    for key, s in data.items():
        if suite not in key:
            continue
        for name, r in s["test_results"].items():
            m = re.match(r"test_([A-Z]\d{2})_", name)
            if m:
                res["TC-" + m.group(1)] = (r["status"] == "Success", (r.get("reason") or "").replace("\n", " "))
    return res, ""

def bytecode():
    art = json.loads((proj / "out" / f"{cname}.sol" / f"{cname}.json").read_text())
    b = art["deployedBytecode"]["object"]
    n = int(b[-4:], 16)            # 끝의 CBOR 메타데이터(소스 해시)를 떼고 비교
    return b[: -(n * 2 + 4)]

try:
    base, err = run()
    assert base is not None, err
    assert all(ok for ok, _ in base.values()), "원본에서 실패하는 테스트가 있다"
    base_code = bytecode()
    cases = sorted(base)
    rows, matrix = [], []
    only = set(os.environ.get("ONLY", "").split()) # 일부 변이체만 다시 돌릴 때: ONLY="M001 M009"
    for m in csv.DictReader(open(mdir / "mutants.csv", encoding="utf-8-sig")):
        if only and m["id"] not in only:
            continue
        tfile.write_text((mdir / f"{m['id']}.sol").read_text(encoding="utf-8"), encoding="utf-8")
        res, err = run()
        if res is None:
            status, failed, note = "invalid", [], re.sub(r"\s+", " ", err)[:160]
        else:
            for c in cases:        # setUp 이 실패하면 케이스가 보고되지 않는다: 전부 실패로 센다
                res.setdefault(c, (False, "setUp failed"))
            failed = [c for c in cases if not res[c][0]]
            same = bytecode() == base_code
            status = "killed" if failed else ("equivalent_bytecode" if same else "survived")
            note = res[failed[0]][1][:120] if failed else ""
            matrix.append([m["id"]] + [0 if res[c][0] else 1 for c in cases])
        rows.append([m["id"], m["operator"], m["function"], m["line"], status, len(failed), " ".join(failed), note])
        print(m["id"], m["operator"], status, len(failed), flush=True)
finally:
    tfile.write_text(orig, encoding="utf-8")

with open(outdir / "mutant_results.csv", "w", newline="", encoding="utf-8-sig") as f:
    w = csv.writer(f)
    w.writerow(["id", "operator", "function", "line", "status", "n_failed", "failed_cases", "first_reason"])
    w.writerows(rows)
with open(outdir / "kill_matrix.csv", "w", newline="", encoding="utf-8-sig") as f:
    w = csv.writer(f)
    w.writerow(["id"] + cases)
    w.writerows(matrix)
