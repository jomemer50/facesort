# Converting to TFLite (do once on dev machine with TensorFlow)

```bash
pip install tensorflow==2.15 onnx2tf
# From the 5.7MB pb (frozen graph):
python - << 'PY'
import tensorflow as tf
# load frozen graph and convert
# See https://github.com/sirius-ai/MobileFaceNet_TF arch/freeze_graph.py
# Then:
# converter = tf.lite.TFLiteConverter.from_frozen_graph(...)
```

Simpler: use pre-converted community tflite:
- https://tfhub.dev/iree/lite-model/mobilefacenet/1
- Or buffalo_sc ONNX -> `onnx2tf -i buffalo_sc.onnx -o mobile_facenet.tflite --quant_type per-channel`

Place final at `mobile/assets/models/mobile_facenet.tflite` (192-d). This repo bundles the 5.7MB pb as source.
