#!/bin/bash
# Headless demo: small runs of the paper's two benchmarks (RepeatedTopK "our agent"
# vs shortest-path replanning baseline) and a sanity check of the outputs.
set -o pipefail
cd /app
NUM_MAPS=${DEMO_NUM_MAPS:-3}
MAP_RUNS=${DEMO_MAP_RUNS:-20}
REAL_RUNS=${DEMO_REAL_RUNS:-10}
GRID=${DEMO_GRID:-64}

echo "[demo] 1/2 auto-generated maps: $NUM_MAPS maps x $MAP_RUNS blockage realizations"
python Automatic_Generated_Maps/run_benchmark.py --num-maps "$NUM_MAPS" --num-runs "$MAP_RUNS" \
    --output demo_results.csv --output-summary demo_summary.json 2>&1 | grep --line-buffered -v -e '%|' -e 'WARNING: The blocked edges disconnected' || exit 1

echo "[demo] 2/2 real DEM map (WV_DEM.tif, ${GRID}x${GRID}): $REAL_RUNS blockage realizations"
python Real_Life_Maps/real_map_benchmark.py --grid-size "$GRID" --num-runs "$REAL_RUNS" \
    --output demo_real_results.csv --output-summary demo_real_summary.json 2>&1 | grep --line-buffered -v -e '%|' -e 'WARNING: The blocked edges disconnected' || exit 1

python - <<'PY'
import json, math, sys
ok = True
a = json.load(open("Automatic_Generated_Maps/demo_summary.json"))
r = json.load(open("Real_Life_Maps/demo_real_summary.json"))
print(f"[demo] auto maps: {a['total_maps']} maps, {a['total_runs']} runs, SP mean {a['overall_sp_mean']:.2f}, "
      f"ours {a['overall_our_mean']:.2f}, improvement {a['overall_improvement_pct']:.2f}%, "
      f"W/T/L {a['total_wins']}/{a['total_ties']}/{a['total_losses']}")
print(f"[demo] real map : {r['valid_runs']}/{r['num_runs']} runs, SP mean {r['sp_mean']:.2f}, ours {r['our_mean']:.2f}, "
      f"improvement {r['improvement_pct']:.2f}%, W/T/L {r['wins']}/{r['ties']}/{r['losses']}")
ok &= a['total_runs'] > 0 and r['valid_runs'] > 0
ok &= all(math.isfinite(x) and x > 0 for x in (a['overall_sp_mean'], a['overall_our_mean'], r['sp_mean'], r['our_mean']))
print("[demo] RESULT:", "PASS" if ok else "FAIL")
sys.exit(0 if ok else 1)
PY
