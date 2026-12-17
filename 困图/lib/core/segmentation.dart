import 'dart:typed_data';
import 'dart:ui' show Size;
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';

/// 人像前景置信度蒙版。
class MaskData {
  final int width;
  final int height;
  final Float32List confidences;

  const MaskData(this.width, this.height, this.confidences);
}

/// 人像前景分割（ML Kit Selfie Segmentation），用于证件照换底色。
class SegmentationService {
  /// 输入 BGRA 像素，返回前景蒙版；失败返回 null。
  Future<MaskData?> segment(Uint8List bgra, int width, int height) async {
    final segmenter = SelfieSegmenter(mode: SegmenterMode.single);
    try {
      final input = InputImage.fromBytes(
        bytes: bgra,
        metadata: InputImageMetadata(
          size: Size(width.toDouble(), height.toDouble()),
          rotation: InputImageRotation.rotation0deg,
          format: InputImageFormat.bgra8888,
          bytesPerRow: width * 4,
        ),
      );
      final mask = await segmenter.processImage(input);
      if (mask == null) return null;
      return MaskData(mask.width, mask.height, Float32List.fromList(mask.confidences));
    } catch (_) {
      return null;
    } finally {
      await segmenter.close();
    }
  }
}
