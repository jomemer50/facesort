# Models — Small On-Device

Desktop uses `buffalo_l` (~330 MB, non-commercial) — too large for mobile store limits (150 MB OTA).

Mobile uses **small quantized TFLite** (~4–15 MB):

- **Recommended:** InsightFace `buffalo_sc` ONNX→TFLite via `onnx2tf -i buffalo_sc.onnx -o mobile_facenet.tflite --quant_type per-channel` (~12 MB, 192-d)
- **Bundled source:** `MobileFaceNet_9925_9680.pb` (5.7 MB frozen graph from sirius-ai/MobileFaceNet_TF) — convert to TFLite via `tf.lite.TFLiteConverter` (see CONVERT.md). Final file at `mobile_facenet.tflite` is a 12KB dummy placeholder until conversion; replace with real converted model.
- **Alternative:** https://tfhub.dev/iree/lite-model/mobilefacenet/1

Place final at `mobile/assets/models/mobile_facenet.tflite` (192-d). Thresholds `lib/config.dart` tuned for 192-d.

License: InsightFace non-commercial research only — OK for non-commercial app.
