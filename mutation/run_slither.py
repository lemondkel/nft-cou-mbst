#!/usr/bin/env python3
"""변이체마다 Slither 를 돌려, 원본에 없던 경고가 새로 생기는지 기록한다.

사용: python3 run_slither.py <원본.sol> <변이체 폴더> <node_modules 경로> <결과 폴더>
환경변수: SOLC(solc 0.8.30 경로, 필수)
옵션은 slither_cmp/RESULTS_SLITHER.md 와 같다(기본 탐지기 전체, node_modules 제외).
경고는 (탐지기, 함수) 쌍으로 비교한다. 원본에 없던 쌍이 하나라도 있으면 '새 경고'로 센다.
"""
import csv, json, os, shutil, subprocess, sys, tempfile
from collections import Counter
from pathlib import Path

orig, mdir, nm, outdir = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]).resolve(), Path(sys.argv[4])
outdir.mkdir(parents=True, exist_ok=True)
tmp = Path(tempfile.mkdtemp())
(tmp / "src").mkdir()
shutil.copytree(orig.parent / "interfaces", tmp / "src" / "interfaces")
target = tmp / "src" / orig.name

def scan(text):
    target.write_text(text, encoding="utf-8")
    out = tmp / "o.json"
    out.unlink(missing_ok=True)
    subprocess.run(["slither", str(target), "--solc", os.environ["SOLC"],
                    "--solc-remaps", f"@openzeppelin/contracts/={nm}/@openzeppelin/contracts/",
                    "--solc-args", "--evm-version cancun --optimize --optimize-runs 200",
                    "--filter-paths", "node_modules", "--json", str(out)],
                   capture_output=True, text=True, cwd=tmp)
    if not out.exists():
        return None
    d = json.loads(out.read_text())
    if not d.get("success"):
        return None
    c = Counter()
    for det in d["results"].get("detectors", []):
        fn = next((e["name"] for e in det["elements"] if e["type"] == "function"), "-")
        if fn == "-":
            fn = next((e.get("type_specific_fields", {}).get("parent", {}).get("name", "-")
                       for e in det["elements"] if e["type"] == "node"), "-")
        c[(det["check"], det["impact"], fn)] += 1
    return c

base = scan(orig.read_text(encoding="utf-8"))
assert base is not None
rows = []
for m in csv.DictReader(open(mdir / "mutants.csv", encoding="utf-8-sig")):
    c = scan((mdir / f"{m['id']}.sol").read_text(encoding="utf-8"))
    if c is None:
        rows.append([m["id"], m["operator"], "invalid", "", ""])
    else:
        new = sorted(k for k in c if c[k] > base.get(k, 0))
        gone = sorted(k for k in base if base[k] > c.get(k, 0))
        rows.append([m["id"], m["operator"], "new_warning" if new else "no_new_warning",
                     "; ".join(f"{a}({b})@{f}" for a, b, f in new),
                     "; ".join(f"{a}({b})@{f}" for a, b, f in gone)])
    print(*rows[-1][:4], flush=True)
with open(outdir / "slither_results.csv", "w", newline="", encoding="utf-8-sig") as f:
    w = csv.writer(f)
    w.writerow(["id", "operator", "status", "new_warnings", "removed_warnings"])
    w.writerows(rows)
(outdir / "slither_baseline.txt").write_text("\n".join(f"{a} ({b}) @ {f} x{n}" for (a, b, f), n in sorted(base.items())) + "\n")
shutil.rmtree(tmp)
