import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Size;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'image_engine.dart';

/// 封装 Google ML Kit 人脸关键点检测，用于瘦脸/大眼定位。
class FaceDetectorService {
  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableContours: false,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  /// 从 BGRA 原始像素检测第一张人脸的关键点。
  Future<FacePoints?> detect(Uint8List bytes, int width, int height) async {
    final inputImage = InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(width.toDouble(), height.toDouble()),
        rotation: InputImageRotation.rotation0deg,
        format: InputImageFormat.bgra8888,
        bytesPerRow: width * 4,
      ),
    );
    final faces = await _detector.processImage(inputImage);
    if (faces.isEmpty) return null;
    final face = faces.first;

    math.Point<double>? pt(FaceLandmarkType type) {
      final lm = face.landmarks[type];
      if (lm == null) return null;
      return math.Point(lm.position.x.toDouble(), lm.position.y.toDouble());
    }

    final le = pt(FaceLandmarkType.leftEye);
    final re = pt(FaceLandmarkType.rightEye);
    final lc = pt(FaceLandmarkType.leftCheek);
    final rc = pt(FaceLandmarkType.rightCheek);
    final nose = pt(FaceLandmarkType.noseBase);
    final mouth = pt(FaceLandmarkType.bottomMouth);

    double faceWidth;
    if (lc != null && rc != null) {
      faceWidth = (lc.x - rc.x).abs();
    } else if (le != null && re != null) {
      faceWidth = (le.x - re.x).abs() * 2.2;
    } else {
      faceWidth = width * 0.3;
    }
    if (faceWidth < 1) faceWidth = width * 0.3;

    return FacePoints(
      leftEye: le,
      rightEye: re,
      leftCheek: lc,
      rightCheek: rc,
      nose: nose,
      mouth: mouth,
      width: faceWidth,
    );
  }

  void close() => _detector.close();
  void dispose() => close();
}
