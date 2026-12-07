# Threshold evaluation

This file tracks how the mobile thresholds in `lib/config.dart` were chosen.
There is **no measured mobile ROC curve yet** — the numbers below are starting
points inherited from the desktop model and must be validated against a labeled
set before shipping.

## Current settings

| Setting | Value | Meaning |
| --- | --- | --- |
| `embeddingDim` | 192 | MobileFaceNet / `buffalo_sc` output size |
| `modelInputSize` | 112 | TFLite input is 112x112 RGB in `[-1, 1]` |
| `matchThreshold` | 0.45 | cosine similarity for reference matching |
| `clusterEps` | 0.55 | cosine distance (`1 - similarity`) for clustering |
| `clusterMinSamples` | 2 | minimum faces per cluster |

These are **not** the desktop `buffalo_l` 512-d values (`matchThreshold = 0.4`,
`clusterEps = 0.55` after the precision refinements in `3f0a607`). Do not copy
thresholds between models — cosine score distributions differ.

## Desktop reference

`python -m scripts.eval_thresholds` (from the repo root) sweeps `CLUSTER_EPS`
on synthetic embeddings and reports cluster purity, unclustered rate, and
false merges for a "same clothes" scenario. That harness is a sanity check for
the clustering algorithm, **not** a recognition benchmark.

## What is still needed for mobile

1. Collect a labeled set of face crops (several people, multiple lighting/angles, plus hard negatives).
2. Run the bundled TFLite model to produce embeddings and record the model SHA-256 from `scripts/fetch_model.py`.
3. Sweep `matchThreshold` and `clusterEps`; record FAR/FRR, cluster purity, and unclustered rate here.
4. Update `lib/config.dart` and this table together with the measured numbers.

Until step 3 is done, treat the current thresholds as provisional.
