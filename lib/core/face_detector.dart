import 'dart:math' as math;
import 'package:image/image.dart' as img;
import 'image_engine.dart';

/// 纯 Dart 人脸关键点估计，不依赖任何原生 SDK / SPM framework。
///
/// 上版使用 google_mlkit_face_detection（Swift Package Manager 引入二进制
/// framework）。在未签名 IPA + Sideloadly 重签链路上，SPM framework 的签名/
/// 嵌入容易失效，导致 dyld 加载失败、启动即闪退。改为纯 Dart 后：
/// - 不引入任何 iOS 原生 framework，侧载不再因插件二进制崩溃；
/// - 用肤色连通域 + 暗区重心启发式估计关键点；
/// - 检测不到人脸返回 null，瘦脸/大眼自动跳过，其余功能不受影响。
class FaceDetectorService {
  /// 从缩略图估计第一张人脸关键点。始终返回，不抛异常。
  Future<FacePoints?> detect(img.Image image) async {
    try {
      return _detect(image);
    } catch (_) {
      return null;
    }
  }

  FacePoints? _detect(img.Image image) {
    final w = image.width;
    final h = image.height;
    if (w < 24 || h < 24) return null;

    // 1) 肤色掩膜（YCbCr 规则，对常见肤色稳健且计算廉价）。
    final mask = List<int>.filled(w * h, 0);
    var skinCount = 0;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = image.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final lum = 0.299 * r + 0.587 * g + 0.114 * b;
        final cb = 128 - 0.169 * r - 0.331 * g + 0.5 * b;
        final cr = 128 + 0.5 * r - 0.419 * g - 0.081 * b;
        if (lum > 40 && lum < 250 && cb > 77 && cb < 135 && cr > 133 && cr < 180) {
          mask[y * w + x] = 1;
          skinCount++;
        }
      }
    }
    // 肤色面积过小：非人像或人脸太远，放弃变形。
    if (skinCount < w * h * 0.02) return null;

    // 2) 行/列投影，取肤色最密集的连续区间，近似人脸框。
    final rowSum = List<int>.filled(h, 0);
    final colSum = List<int>.filled(w, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (mask[y * w + x] == 1) {
          rowSum[y]++;
          colSum[x]++;
        }
      }
    }
    final rowPeak = _peakRange(rowSum);
    final colPeak = _peakRange(colSum);
    if (rowPeak == null || colPeak == null) return null;

    final left = colPeak.start;
    final right = colPeak.end;
    final top = rowPeak.start;
    final bottom = rowPeak.end;
    final faceW = right - left;
    final faceH = bottom - top;
    if (faceW < w * 0.06 || faceH < h * 0.06) return null;

    final ratio = faceW / faceH;
    if (ratio < 0.45 || ratio > 1.8) return null;

    // 3) 眼睛：在脸上部 22%~48% 区间分左右两半，取暗度重心。
    final eyeY0 = top + (faceH * 0.22).round();
    final eyeY1 = top + (faceH * 0.48).round();
    final half = faceW ~/ 2;
    final leftEye = half > 0 ? _darkCentroid(image, left, left + half, eyeY0, eyeY1) : null;
    final rightEye = half > 0 ? _darkCentroid(image, left + half, right, eyeY0, eyeY1) : null;

    final cx = (left + right) / 2;
    final cy = (top + bottom) / 2;
    return FacePoints(
      leftEye: leftEye,
      rightEye: rightEye,
      leftCheek: math.Point(left + faceW * 0.16, cy + faceH * 0.12),
      rightCheek: math.Point(right - faceW * 0.16, cy + faceH * 0.12),
      nose: math.Point(cx, cy + faceH * 0.08),
      mouth: math.Point(cx, bottom - faceH * 0.12),
      width: faceW.toDouble(),
    );
  }

  /// 数组中"高于均值 15%"的最长连续区间。
  ({int start, int end})? _peakRange(List<int> values) {
    if (values.isEmpty) return null;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final threshold = mean * 1.15;
    var bestStart = -1;
    var bestEnd = -1;
    var curStart = -1;
    for (var i = 0; i < values.length; i++) {
      if (values[i] > threshold) {
        if (curStart < 0) curStart = i;
        final len = i - curStart;
        final bestLen = bestStart < 0 ? 0 : bestEnd - bestStart;
        if (len > bestLen) {
          bestStart = curStart;
          bestEnd = i;
        }
      } else {
        curStart = -1;
      }
    }
    if (bestStart < 0 || bestEnd - bestStart < 3) return null;
    return (start: bestStart, end: bestEnd);
  }

  /// 矩形内按"暗度三次方"加权求重心，估计眼睛位置。
  math.Point<double>? _darkCentroid(
      img.Image image, int x0, int x1, int y0, int y1) {
    var sx = 0.0;
    var sy = 0.0;
    var sw = 0.0;
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        final p = image.getPixel(x, y);
        final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        final weight = math.pow(1 - lum / 255, 3).toDouble();
        sx += x * weight;
        sy += y * weight;
        sw += weight;
      }
    }
    if (sw <= 0) return null;
    return math.Point(sx / sw, sy / sw);
  }

  void dispose() {}
  void close() {}
}
