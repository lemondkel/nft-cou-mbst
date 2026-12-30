// forge test --json 출력을 케이스별 결과 CSV 로 바꾼다.
// 사용: node scripts/results_to_csv.mjs results/forge.json > results/case_results.csv
import { readFileSync } from "node:fs";

const raw = JSON.parse(readFileSync(process.argv[2], "utf8"));
const rows = {};
for (const [suiteKey, suite] of Object.entries(raw)) {
  const version = suiteKey.includes("V1Spec") ? "V1" : suiteKey.includes("V2Spec") ? "V2" : null;
  if (!version) continue;
  for (const [name, r] of Object.entries(suite.test_results)) {
    const m = name.match(/^test_([A-Z]\d{2})_/);
    if (!m) continue;
    const id = `TC-${m[1]}`;
    rows[id] ??= { id, test: name.replace(/\(\)$/, "") };
    rows[id][version] = r.status === "Success" ? "PASS" : "FAIL";
    if (r.status !== "Success") rows[id][`${version}_reason`] = (r.reason ?? "").replace(/[\r\n,]+/g, " ");
  }
}
const ids = Object.keys(rows).sort();
console.log("TC ID,test,V1,V2,V1 실패 사유");
for (const id of ids) {
  const r = rows[id];
  console.log([r.id, r.test, r.V1 ?? "", r.V2 ?? "", r.V1_reason ?? ""].join(","));
}
const v1fail = ids.filter((i) => rows[i].V1 === "FAIL").length;
const v2fail = ids.filter((i) => rows[i].V2 === "FAIL").length;
console.error(`cases=${ids.length} V1 FAIL=${v1fail} V2 FAIL=${v2fail}`);
