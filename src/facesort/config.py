from pathlib import Path

APP_NAME = "FaceSort"
DEFAULT_MODEL = "buffalo_l"
DEFAULT_DET_THRESH = 0.5
DEFAULT_DET_SIZE = (640, 640)

# Recognition tuning (cosine similarity in [-1, 1]; higher = more similar)
# Tightened for precision (was 0.4/0.6) — reduces same-clothes merging.
# Loose preset still available via explicit eps/threshold args.
MATCH_THRESHOLD = 0.55        # face <-> reference/centroid match (similarity)
CLUSTER_EPS = 0.45            # clustering connect threshold as COSINE DISTANCE (1 - sim) -> thr 0.55
CLUSTER_MIN_SAMPLES = 2      # min faces to form a cluster (kept 2 for small libraries; post-filter splits contaminated)
UNKNOWN_LABEL = "Unknown"

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".tif", ".tiff"}

INSIGHTFACE_ROOT = Path.home() / ".insightface"
