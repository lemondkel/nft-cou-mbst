#!/usr/bin/env python3
"""결과 CSV 에서 SUMMARY.md 를 만든다. 사용: python3 summarize.py"""
import csv, collections
R = lambda p: list(csv.DictReader(open(p, encoding="utf-8-sig")))
r = R("results_V2/mutant_results.csv")
g = {x["id"]: x for x in R("results_V2_gap/mutant_results.csv")}
s = {x["id"]: x for x in R("results_V2/slither_results.csv")}
sv = {x["id"]: x for x in R("survivor_analysis.csv")}
OPS = [("AGD", "인가 가드 삭제"), ("ASR", "인가 주체 치환"), ("ACW", "인가 조건 약화·반전"), ("PRD", "금지 해제"),
       ("IVD", "입력·존재 검증 삭제"), ("EBS", "만료 경계 이동"), ("EXD", "만료 검사 삭제"), ("RCD", "잔존 권한 정리 삭제·조건 변경"),
       ("SWD", "권리 상태 기록 삭제"), ("HED", "이력 이벤트 삭제"), ("HEA", "이력 이벤트 인자 교체")]
pct = lambda a, b: f"{100 * a / b:.1f}%"
out = ["# 변이 분석 요약 (COURightsV2, 74건 명세)", "",
       "| 연산자 | 뜻 | 생성 | 컴파일 불가 | 유효 | 74건 검출 | 놓침 | 검출률 | 보강 뒤 검출 | Slither 새 경고 |", "|---|---|--:|--:|--:|--:|--:|--:|--:|--:|"]
T = collections.Counter()
for o, name in OPS:
    xs = [x for x in r if x["operator"] == o]
    inv = sum(x["status"] == "invalid" for x in xs); v = len(xs) - inv
    k = sum(x["status"] == "killed" for x in xs)
    kg = k + sum(g.get(x["id"], {}).get("status") == "killed" for x in xs)
    sl = sum(s[x["id"]]["status"] == "new_warning" for x in xs)
    out.append(f"| {o} | {name} | {len(xs)} | {inv} | {v} | {k} | {v - k} | {pct(k, v)} | {kg} | {sl} |")
    T.update(gen=len(xs), inv=inv, v=v, k=k, kg=kg, sl=sl)
out.append(f"| 합계 | | {T['gen']} | {T['inv']} | {T['v']} | {T['k']} | {T['v'] - T['k']} | {pct(T['k'], T['v'])} | {T['kg']} | {T['sl']} |")
eq = sum(x["classification"] == "동치" for x in sv.values())
out += ["", f"- 변이 점수(74건): {T['k']}/{T['v']} = {pct(T['k'], T['v'])}. 동치 {eq}개를 빼면 {T['k']}/{T['v'] - eq} = {pct(T['k'], T['v'] - eq)}",
        f"- 보강 케이스 G01–G08 을 더하면: {T['kg']}/{T['v'] - eq} = {pct(T['kg'], T['v'] - eq)} (동치 제외)"]
valid = [x for x in r if x["status"] != "invalid"]
both = [x["id"] for x in valid if x["status"] == "killed" and s[x["id"]]["status"] == "new_warning"]
sl_only = [x["id"] for x in valid if x["status"] != "killed" and s[x["id"]]["status"] == "new_warning"]
neither = [x["id"] for x in valid if x["status"] != "killed" and s[x["id"]]["status"] != "new_warning"]
out += [f"- Slither: 유효 변이체 {T['v']}개 중 새 경고 {T['sl']}개(모두 tx-origin). 둘 다 검출 {len(both)}({' '.join(both)}), Slither 만 {len(sl_only)}({' '.join(sl_only)}), 테스트만 {T['k'] - len(both)}, 둘 다 놓침 {len(neither)}",
        "- 수식어 안의 tx.origin(M003)은 Slither 가 경고하지 않았다"]
k1 = sum(x["n_failed"] == "1" for x in r if x["status"] == "killed")
out += [f"- 검출된 {T['k']}개 중 케이스 1건만으로 검출된 변이체: {k1}개", "", "## 놓친 변이체", "",
        "| ID | 연산자 | 함수 | 분류 | 빈틈 | 보강 케이스 | 설명 |", "|---|---|---|---|---|---|---|"]
for i, x in sv.items():
    out.append(f"| {i} | {x['operator']} | {x['function']} | {x['classification']} | {x['gap']} | {x['killed_by_gap_case']} | {x['note']} |")
open("SUMMARY.md", "w", encoding="utf-8").write("\n".join(out) + "\n")
print("\n".join(out))
