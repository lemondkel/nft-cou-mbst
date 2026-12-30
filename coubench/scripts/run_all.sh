#!/usr/bin/env bash
# V1·V2 명세 테스트와 Gas 바닥선을 돌리고 results/ 에 남긴다.
# solc 를 직접 지정하려면: SOLC=/path/to/solc-0.8.30 scripts/run_all.sh
set -u
cd "$(dirname "$0")/.."
FORGE=${FORGE:-forge}
USE=${SOLC:+--use $SOLC}
mkdir -p results
$FORGE --version | head -1 > results/env.txt
$FORGE test $USE --match-contract 'V[12]Spec' --json > results/forge.json || true
node scripts/results_to_csv.mjs results/forge.json > results/case_results.csv
$FORGE test $USE --match-contract GasBench > /dev/null
cp snapshots/V0.json results/gas_V0.json
cp snapshots/V2.json results/gas_V2.json
echo "결과: results/case_results.csv, results/gas_V0.json, results/gas_V2.json"
