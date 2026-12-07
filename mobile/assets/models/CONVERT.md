# Producing `mobile_facenet.tflite`

The final model is **not checked in** (binary, 4–15 MB). Convert it once on a
dev machine, then place it here or install it with `scripts/fetch_model.py`.

Target contract used by `lib/config.dart` and `face_engine_mlkit_tflite.dart`:

- input  `1 x 112 x 112 x 3`, RGB pixels normalized to `[-1, 1]`
- output `1 x 192` embedding (cosine thresholds are tuned for 192-d)

## Option A — convert InsightFace `buffalo_sc` (recommended, ~12 MB)

```bash
pip install onnx onnx2tf
# buffalo_sc.onnx comes from insightface model zoo (non-commercial research use)
# -o is an OUTPUT FOLDER (onnx2tf writes model_*.tflite inside it)
onnx2tf -i buffalo_sc.onnx -o buffalo_sc_tflite --quant_type per-channel
cp buffalo_sc_tflite/model_*.tflite mobile_facenet.tflite   # pick the right one
python ../../scripts/fetch_model.py mobile_facenet.tflite
```

If the output shape is 512-d instead of 192-d, update `AppConfig.embeddingDim`
and re-tune `matchThreshold` / `clusterEps` in `lib/config.dart`.

## Option B — convert the MobileFaceNet frozen graph

The graph is **not bundled** in this repo; download it from
`sirius-ai/MobileFaceNet_TF` (release `MobileFaceNet_9925_9680.pb`, ~5.7 MB).

```bash
pip install "tensorflow==2.15"
python - <<'PY'
import tensorflow as tf

PB = "MobileFaceNet_9925_9680.pb"
# Inspect the graph first to find the real tensor names:
#   [op.name for op in tf.Graph().get_operations()]
converter = tf.lite.TFLiteConverter.from_frozen_graph(
    PB,
    input_arrays=["input"],       # verify against the upstream model
    output_arrays=["embeddings"], # verify against the upstream model
)
converter.optimizations = [tf.lite.Optimize.DEFAULT]
open("mobile_facenet.tflite", "wb").write(converter.convert())
PY
python ../../scripts/fetch_model.py mobile_facenet.tflite
```

The tensor names above are placeholders — confirm them with the upstream
`freeze_graph.py` at <https://github.com/sirius-ai/MobileFaceNet_TF>.

## Option C — community pre-converted TFLite

<https://tfhub.dev/iree/lite-model/mobilefacenet/1> — download the TFLite file
and verify its output shape before use.

## Install / verify

```bash
python ../../scripts/fetch_model.py path/to/mobile_facenet.tflite
```

The script refuses files under 100 KB and prints a SHA-256 so the exact model
used in an evaluation can be recorded.
