# Models — Small On-Device

Desktop uses `buffalo_l` (~330 MB, non-commercial) — too large for mobile store limits (150 MB OTA).

Mobile uses a **small quantized TFLite** (~4–15 MB). The binary is **not checked into git**;
convert or download it once, then install it with:

```bash
python scripts/fetch_model.py path/to/mobile_facenet.tflite
```

`scripts/fetch_model.py` also accepts a direct URL and prints a SHA-256 for reproducibility.

Options (in detail, with exact input/output contract): see `CONVERT.md`.

- **Recommended:** InsightFace `buffalo_sc` ONNX → TFLite via `onnx2tf` (~12 MB, 192-d).
- **Alternative:** MobileFaceNet frozen graph from `sirius-ai/MobileFaceNet_TF` (~5.7 MB source, not bundled).
- **Pre-converted:** <https://tfhub.dev/iree/lite-model/mobilefacenet/1>.

The engine expects `1 x 112 x 112 x 3` RGB input normalized to `[-1, 1]` and a
192-d embedding. Thresholds in `lib/config.dart` are tuned for 192-d cosine.
Without the model, `flutter analyze` / `flutter test` still work, but face
detection will fail at runtime with `Interpreter.fromAsset`.

License: InsightFace models are non-commercial research use only — check before any commercial deployment.
