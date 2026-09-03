# Models — Small On-Device

Desktop uses `buffalo_l` (~330 MB, non-commercial) — too large for mobile store limits (150 MB OTA).

Mobile uses **small quantized TFLite** (~4–15 MB):

- **Recommended:** InsightFace `buffalo_sc` (RetinaFace + MobileFaceNet) quantized via `onnx2tf` → `mobile_facenet.tflite` (~12 MB, 192-d or 512-d). Script: `python -m onnx2tf -i buffalo_sc.onnx -o tflite --quant_type per-channel`
- **Alternative:** Public `mobilefacenet.tflite` (192-d, 4 MB, https://github.com/sirius-ai/MobileFaceNet_TF) or `facenet_512.tflite`.

Place file at:
```
mobile/assets/models/mobile_facenet.tflite
```

Thresholds in `lib/config.dart` are tuned for 192-d cosine (`MATCH_THRESHOLD=0.45`, `CLUSTER_EPS=0.55`). Retune with `mobile/test/model_eval_test.dart` if you swap model.

License: InsightFace models non-commercial research only — OK since app is non-commercial. For any commercial fork, replace with MIT-licensed MobileFaceNet.
