// MLKit + TFLite implementation of FaceEngine (small model ~12 MB)
// Mirrors src/facesort/core/face_engine.py FaceEngine
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Size;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import '../config.dart';
import '../core/face_engine.dart';
import '../core/models.dart';

class MlKitTfliteEngine implements FaceEngine {
  final FaceDetector _detector;
  final Interpreter _interpreter;

  MlKitTfliteEngine._(this._detector, this._interpreter);

  static Future<MlKitTfliteEngine> create() async {
    final options = FaceDetectorOptions(
      enableLandmarks: true,
      performanceMode: FaceDetectorMode.accurate,
    );
    final detector = FaceDetector(options: options);
    final interpreter = await Interpreter.fromAsset(AppConfig.modelAsset);
    return MlKitTfliteEngine._(detector, interpreter);
  }

  @override
  Future<List<Face>> detectBytes(Uint8List jpegBytes, String imageId) async {
    // Write to temp file for MLKit file path API (more reliable than fromBytes)
    final tmp = File('${Directory.systemTemp.path}/facesort_$imageId.jpg');
    await tmp.writeAsBytes(jpegBytes);
    return detectFile(tmp.path, imageId: imageId);
  }

  @override
  Future<List<Face>> detectFile(String imagePath, {String? imageId}) async {
    final id = imageId ?? imagePath;
    final inputImage = InputImage.fromFilePath(imagePath);
    final faces = await _detector.processImage(inputImage);
    final fileBytes = await File(imagePath).readAsBytes();
    final decoded = img.decodeImage(fileBytes);
    if (decoded == null) return [];

    final out = <Face>[];
    for (final f in faces) {
      final box = f.boundingBox;
      if (box.width <= 0 || box.height <= 0) continue;
      // Crop & resize to 112x112 for MobileFaceNet
      final x1 = box.left.clamp(0, decoded.width - 1).toInt();
      final y1 = box.top.clamp(0, decoded.height - 1).toInt();
      final x2 = box.right.clamp(0, decoded.width).toInt();
      final y2 = box.bottom.clamp(0, decoded.height).toInt();
      final w = (x2 - x1).clamp(1, decoded.width);
      final h = (y2 - y1).clamp(1, decoded.height);
      final cropped = img.copyCrop(decoded, x: x1, y: y1, width: w, height: h);
      final resized =
          img.copyResize(cropped, width: AppConfig.modelInputSize, height: AppConfig.modelInputSize);
      final embedding = _embed(resized);
      // MLKit doesn't give detScore; use 1.0 if landmarks present
      out.add(Face(
        bbox: [box.left.toDouble(), box.top.toDouble(), box.right.toDouble(), box.bottom.toDouble()],
        detScore: 1.0,
        embedding: embedding,
        kps: null,
        imageId: id,
        assetPath: imagePath,
      ));
    }
    return out;
  }

  Float32List _embed(img.Image face112) {
    // Normalize to [-1,1] or [0,1] depending on model; MobileFaceNet expects [-1,1]
    final input = List.generate(
        1,
        (_) => List.generate(
            AppConfig.modelInputSize,
            (y) => List.generate(AppConfig.modelInputSize, (x) {
                  final p = face112.getPixel(x, y);
                  return [
                    (p.r / 127.5) - 1.0,
                    (p.g / 127.5) - 1.0,
                    (p.b / 127.5) - 1.0,
                  ];
                })));
    final output = List.filled(1 * AppConfig.embeddingDim, 0.0).reshape([1, AppConfig.embeddingDim]);
    _interpreter.run(input, output);
    return Float32List.fromList(output[0].cast<double>());
  }

  @override
  void dispose() {
    _detector.close();
    _interpreter.close();
  }
}
