"""Place the on-device face model at assets/models/mobile_facenet.tflite.

The .tflite file is intentionally gitignored (binary, 4-15 MB) and must be
supplied on each dev machine / CI runner:

    python scripts/fetch_model.py <local-file-or-url>

With no argument the script looks for FACESORT_MODEL_URL in the environment.
A URL must point directly at the converted 192-d / 112x112 TFLite file.

See assets/models/CONVERT.md for conversion from buffalo_sc ONNX or the
MobileFaceNet frozen graph.
"""
from __future__ import annotations

import hashlib
import os
import shutil
import sys
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "assets" / "models" / "mobile_facenet.tflite"
MIN_BYTES = 100_000


def main() -> int:
    source = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("FACESORT_MODEL_URL")
    if not source:
        print(
            "No model supplied. Pass a local converted .tflite path or a direct URL,\n"
            "or set FACESORT_MODEL_URL. See assets/models/CONVERT.md.",
            file=sys.stderr,
        )
        return 2

    if source.startswith(("http://", "https://")):
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td) / "model.tflite"
            urllib.request.urlretrieve(source, tmp)
            return install(tmp)
    return install(Path(source).expanduser())


def install(src: Path) -> int:
    if not src.is_file():
        print(f"Not a file: {src}", file=sys.stderr)
        return 2
    size = src.stat().st_size
    if size < MIN_BYTES:
        print(
            f"Refusing to install {src}: {size} bytes is too small for a real model "
            f"(expected > {MIN_BYTES}). It may be a placeholder or an HTML error page.",
            file=sys.stderr,
        )
        return 1
    DEST.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, DEST)
    digest = hashlib.sha256(DEST.read_bytes()).hexdigest()
    print(f"Installed {DEST} ({size} bytes, sha256 {digest})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
