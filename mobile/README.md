# FaceSort Mobile (Flutter)

On-device photo sorting for **iOS 17+** and **Android 14+**. Port of desktop FaceSort (`src/facesort`) to Flutter — face detection via `google_mlkit_face_detection`, embeddings via small quantized `MobileFaceNet` / `buffalo_sc` TFLite (~4–15 MB), clustering + matching in pure Dart, albums created in Photos.

> Desktop docs: `../README.md`. Mobile keeps everything on-device, non-destructive, group photos → each person's album.

## Requirements
- Flutter >=3.22, Dart >=3.4 (`flutter --version`)
- Xcode 15+ (iOS 17), Android SDK 34 (Android 14), `flutter doctor`
- No Python needed on device; small model bundled under `assets/models/`

## Setup
```bash
cd mobile
flutter pub get
# Download small model (4–15 MB) if not bundled:
# place at assets/models/mobile_facenet.tflite
# e.g. buffalo_sc quantized or MobileFaceNet 192d
dart run build_runner build --delete-conflicting-outputs  # for drift
flutter run                # choose iOS/Android device
flutter test               # core unit tests (no device needed)
```

## Model
`assets/models/README.md` explains source. Primary: InsightFace `buffalo_sc` ONNX→TFLite via `onnx2tf` or public `mobilefacenet.tflite` (192-d). Thresholds `lib/config.dart` (`MATCH_THRESHOLD`, `CLUSTER_EPS`) tuned for this model (not desktop `buffalo_l` 512-d). See `docs/model_eval.md` for ROC.

## Project layout
```
lib/
  config.dart           # thresholds, image extensions, model path
  core/                 # pure Dart port of src/facesort/core
    models.dart         # Face, Person
    similarity.dart     # cosine, meanEmbedding
    cache.dart          # drift SQLite (assetId+mtime)
    clustering.dart     # k-NN graph + union-find (no FAISS)
    matcher.dart        # PersonMatcher centroid
    sorter.dart         # album export + dedup
    pipeline.dart       # Session (scan/cluster/sort)
    face_engine.dart    # abstract FaceEngine
  services/
    photo_scanner.dart  # photo_manager wrapper
    face_engine_mlkit_tflite.dart # MLKit + TFLite impl
    permissions.dart
    album_export.dart
  ui/screens/           # library_picker, scan, cluster_review, references, selfie, result
  app.dart / main.dart
```

## Permissions
- iOS `Info.plist`: `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `NSCameraUsageDescription`
- Android `AndroidManifest.xml`: `READ_MEDIA_IMAGES`, `READ_MEDIA_VISUAL_USER_SELECTED`, `CAMERA`

## Build
```bash
flutter build ipa --release  # TestFlight
flutter build appbundle       # Play Console
```

## Branch
This lives on `mobile/flutter` (separate from `main`). Desktop build `../build.py` / PyInstaller unchanged.
