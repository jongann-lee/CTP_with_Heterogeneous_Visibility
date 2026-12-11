# CTP with Heterogeneous Visibility (IROS 2026) - headless CPU demo
#
# Pure-Python (networkx/numpy/scipy/rasterio) planner; no GPU, no ROS, no training.
#
# Build:
#   docker build --progress=plain -t osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo .
# Run the default demo (small versions of the paper's two benchmarks:
# auto-generated maps + real West Virginia DEM map; RepeatedTopK vs shortest-path replanning):
#   docker run --rm --cpus=3 -e NVIDIA_VISIBLE_DEVICES=void --name osrr_ctp \
#     osrr/jongann-lee__ctp_with_heterogeneous_visibility:demo
# Tune sizes with env vars: DEMO_NUM_MAPS (3), DEMO_MAP_RUNS (20), DEMO_REAL_RUNS (10), DEMO_GRID (64).
# Full paper benchmarks (hours):
#   docker run --rm ... IMAGE python Automatic_Generated_Maps/run_benchmark.py --num-maps 50 --num-runs 200
#   docker run --rm ... IMAGE python Real_Life_Maps/real_map_benchmark.py --num-runs 200
FROM python:3.12-slim-bookworm

ENV PYTHONUNBUFFERED=1 MPLBACKEND=Agg PIP_NO_CACHE_DIR=1

# rasterio wheels need libexpat (missing from the slim image)
RUN apt-get update && apt-get install -y --no-install-recommends libexpat1 \
 && rm -rf /var/lib/apt/lists/*

# Versions pinned from upstream uv.lock (pyproject lists the typo'd "tdqm"; the code imports tqdm)
RUN pip install \
      numpy==2.3.3 scipy==1.16.2 networkx==3.5 matplotlib==3.10.6 \
      rasterio==1.5.0 tqdm==4.67.1

WORKDIR /app
COPY . /app
RUN chmod +x /app/docker/run_demo.sh

CMD ["/app/docker/run_demo.sh"]
