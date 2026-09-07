"""Local precision eval harness — sweep CLUSTER_EPS / MATCH_THRESHOLD.

Synthetic, no network, stays local. Run: python -m scripts.eval_thresholds
or: python scripts/eval_thresholds.py

Reports cluster purity, unclustered rate, false merges for same-clothes scenario.
"""
from __future__ import annotations

import numpy as np

from facesort.core.clustering import cluster_embeddings, count_clusters, group_by_label
from facesort.core.models import Face
from facesort.core.similarity import cosine_similarity

def _norm(v: np.ndarray) -> np.ndarray:
    return v / np.linalg.norm(v)

def _face(emb: np.ndarray) -> Face:
    return Face(bbox=[0,0,1,1], det_score=0.9, embedding=emb)

def _make_cluster(base: np.ndarray, n: int, noise: float, rng: np.random.Generator) -> list[np.ndarray]:
    out=[]
    for _ in range(n):
        e = base + noise * rng.standard_normal(512).astype(np.float32)
        e = e / np.linalg.norm(e)
        out.append(e.astype(np.float32))
    return out

def eval_same_clothes():
    print("=== Same-clothes precision test ===")
    rng = np.random.default_rng(42)
    # Two distinct identities with a shared 'clothes' direction that makes them partly similar
    # Base vectors are random but then nudged toward common vector to get cosine ~0.45-0.5
    common = _norm(rng.standard_normal(512).astype(np.float32))
    b1 = _norm(rng.standard_normal(512).astype(np.float32) * 0.9 + common*0.4)
    b2 = _norm(rng.standard_normal(512).astype(np.float32) * 0.9 + common*0.4)
    # cosine between b1 and b2 ~0.3-0.5 depending on rng
    print(f" base cosine b1/b2 = {cosine_similarity(b1,b2):.3f}")
    embs = _make_cluster(b1, 12, 0.03, rng) + _make_cluster(b2, 12, 0.03, rng)
    faces = [_face(e) for e in embs]
    for eps in [0.6, 0.5, 0.45, 0.40, 0.35]:
        thr = 1-eps
        labels = cluster_embeddings(embs, eps=eps, min_samples=3)
        nc = count_clusters(labels)
        n_noise = list(labels).count(-1)
        # check false merge: if nc==1 means merged
        status = "MERGED (bad, over-general)" if nc==1 else f"{nc} clusters"
        print(f"  eps {eps:.2f} thr {thr:.2f} -> {status}, noise={n_noise}")

def eval_unclustered():
    print("\n=== Unclustered determinism test ===")
    rng = np.random.default_rng(123)
    bA = _norm(rng.standard_normal(512).astype(np.float32))
    bB = _norm(rng.standard_normal(512).astype(np.float32))
    # Two real clusters + 4 solo faces each close to A (should not be unclustered randomly)
    embs = _make_cluster(bA, 8, 0.02, rng) + _make_cluster(bB, 8, 0.02, rng)
    # solo faces near A
    solos = _make_cluster(bA, 4, 0.04, rng)
    all_embs = embs + solos
    for eps in [0.6, 0.45]:
        labels = cluster_embeddings(all_embs, eps=eps, min_samples=3)
        from collections import Counter
        c = Counter(labels)
        print(f" eps {eps} -> distribution {dict(c)} ( -1 is Unclustered)")

if __name__ == "__main__":
    eval_same_clothes()
    eval_unclustered()
    print("\nDone. Tight eps ~0.45 should give 2 clean clusters, loose 0.6 merges. Noise should be low for clear faces.")
