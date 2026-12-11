---
venue: IROS
year: 2026
repo: jongann-lee__CTP_with_Heterogeneous_Visibility
url: https://github.com/jongann-lee/CTP_with_Heterogeneous_Visibility
commit: deee8b4
paper: Navigating in Uncertain Environments with Heterogeneous Visibility
languages: Python, Jupyter Notebook
ros: none
upstream_docker: none
replication_files: Dockerfile, .dockerignore, docker/run_demo.sh
base_image: python:3.12-slim-bookworm
gpu_required: "no"
data: bundled (Real_Life_Maps/WV_DEM.tif 32 MB; synthetic maps generated)
demo: small runs of the paper's two benchmarks (auto-generated maps and the real West Virginia DEM map), RepeatedTopK vs shortest-path replanning
run_command: docker build -t osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo . && docker run --rm --cpus=3 -e NVIDIA_VISIBLE_DEVICES=void osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo
result: success
result_detail: "auto maps: 10 maps, 197 runs, SP 45.49 vs ours 42.95 (+5.6%); WV DEM 64x64: 10 runs, SP 153.52 vs ours 157.27 (-2.5%, upstream 200 runs: -1.07%); RESULT: PASS in 3m53s"
fixes: wrote Dockerfile with versions from uv.lock (pyproject lists typo package tdqm, code needs tqdm); added libexpat1 for rasterio wheels on slim image; demo writes demo_* outputs so committed results are not overwritten
image_size: 618 MB
build_minutes: 1
work_minutes: 30
date: "2026-12-11"
---

## Summary

Pure-Python planner for multi-target navigation on graphs with uncertain (possibly blocked) edges and heterogeneous,
terrain-dependent visibility. The proposed `RepeatedTopK` agent is compared against a shortest-path replanning agent on
auto-generated maps and on a real DEM (West Virginia). A `python:3.12-slim` image with the versions from `uv.lock` runs
reduced versions of both benchmarks headlessly in about 4 minutes on 3 CPUs and prints `[demo] RESULT: PASS`. No GPU, ROS or training.

## Repository

- README is empty; `main.py` is the uv placeholder ("Hello from uncertain-edge-tsp!").
- Method: `Single_Agent/repeated_topk.py` (RepeatedTopK), `Single_Agent/lin_kernighan_tsp.py`, `Graph_Generation/target_graph.py` (diverse candidate paths via stochastic accumulated blockage sampling).
- Benchmarks: `Automatic_Generated_Maps/run_benchmark.py` (synthetic maps from `map_generator.py`), `Real_Life_Maps/real_map_benchmark.py` (bundled `WV_DEM.tif`, polytope line-of-sight visibility, oval blockages). Committed results: `benchmark_summary.json` (150 maps, 29002 runs, +1.81%), `real_map_summary.json` (200 runs, SP 154.26 vs ours 155.91, -1.07%).
- Notebooks and `benchmark.py` are earlier experiments.

## Steps

1. Read the code: no README, entry points are the two benchmark scripts with argparse (`--num-maps`, `--num-runs`, `--grid-size`, `--output*`). Outputs are written next to the scripts, so the demo uses `demo_*` filenames (inside the container) to avoid overwriting the committed results.
2. `pyproject.toml` depends on `tdqm` (a typo squat package) while the code imports `tqdm`; installed the `uv.lock` pins directly with pip: numpy 2.3.3, scipy 1.16.2, networkx 3.5, matplotlib 3.10.6, rasterio 1.5.0, tqdm 4.67.1.
3. First run: synthetic benchmark OK, real-map benchmark failed: `ImportError: libexpat.so.1: cannot open shared object file` (rasterio wheel on python:3.12-slim). Fixed by `apt-get install libexpat1`.
4. Second run: both benchmarks completed, PASS. Filtered tqdm bars and repeated "blocked edges disconnected the graph" warnings from the demo output; added `grep --line-buffered` so output streams live; quick re-check with tiny parameters also PASS.
5. Observations: `--num-maps 3` (and even 1) still benchmarks 10 maps because `generate_map_suite` returns its full suite per batch. The RepeatedTopK agent is not seeded: two runs on the same maps gave "ours" 44.49 and 42.95 (SP identical 45.49). The real-map oval placement (seed 42) reproduced exactly the upstream ovals ((59,55), (26,33), (2,6)).

## Result

```
Total maps benchmarked: 10
Total valid runs:       197
Overall SP mean cost:   45.49
Overall Our mean cost:  42.95
Overall improvement:    5.58%
Win/Tie/Loss:           35/132/30
...
Graph: 4096 nodes, 16128 edges
  Oval 0: center=(59,55), rx=5, ry=3, nodes=44, type=shortest_path
  Oval 1: center=(26,33), rx=4, ry=4, nodes=49, type=shortest_path
  Oval 2: center=(2,6), rx=4, ry=4, nodes=43, type=shortest_path
SP Agent:  Mean Path Cost: 153.52  Avg Runtime: 3.0999s
Our Agent (RepeatedTopK): Mean Path Cost: 157.27  Avg Runtime: 11.1767s
Improvement: -2.45%   Win/Tie/Loss: 2/0/8
[demo] auto maps: 10 maps, 197 runs, SP mean 45.49, ours 42.95, improvement 5.58%, W/T/L 35/132/30
[demo] real map : 10/10 runs, SP mean 153.52, ours 157.27, improvement -2.45%, W/T/L 2/0/8
[demo] RESULT: PASS
real	3m52.584s
```

Consistent with the committed upstream results (synthetic: small positive improvement with many ties; real map: SP ~154, ours ~156, slightly negative on this oval configuration).

## How to reproduce

```bash
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/jongann-lee__CTP_with_Heterogeneous_Visibility.git
cd jongann-lee__CTP_with_Heterogeneous_Visibility
docker build --progress=plain -t osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo .
docker run --rm --cpus=3 osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo
# sizes: -e DEMO_NUM_MAPS=3 -e DEMO_MAP_RUNS=20 -e DEMO_REAL_RUNS=10 -e DEMO_GRID=64
# full paper benchmarks (hours):
docker run --rm osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo python Automatic_Generated_Maps/run_benchmark.py --num-maps 50 --num-runs 200
docker run --rm osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo python Real_Life_Maps/real_map_benchmark.py --num-runs 200
```

## Limitations / notes

- Reduced run counts (20 realizations per synthetic map, 10 on the real map vs 200 in the paper); full runs are possible with the commands above but take hours on CPU (~11 s per RepeatedTopK run on the 64x64 DEM).
- RepeatedTopK uses unseeded randomness, so "ours" numbers vary between runs.
- Notebooks (`*.ipynb`) and the alternative baselines (RPP, VOI, value iteration) were not run.
- CPU only; no GPU path exists or is needed.
