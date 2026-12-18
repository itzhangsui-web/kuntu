import 'dart:math' as math;
import 'dart:typed_data';

/// 人像前景置信度蒙版（0..1，1=确定前景）。
class MaskData {
  final int width;
  final int height;
  final Float32List confidences;

  const MaskData(this.width, this.height, this.confidences);
}

/// 纯 Dart 人像前景分割，不依赖任何原生 SDK / SPM framework。
///
/// 上版使用 google_mlkit_selfie_segmentation（Swift Package Manager 二进制
/// framework），在未签名 IPA + Sideloadly 重签链路上 framework 签名/嵌入失效
/// 会导致 dyld 加载失败、启动即闪退。改为纯 Dart 后不再引入任何 iOS 原生
/// framework。算法：中心区域取前景颜色模型（高斯混合的简化），结合像素与
/// 前景/背景模型的色距比和中心先验，生成软置信度蒙版，足够证件照换底使用。
class SegmentationService {
  /// 输入 BGRA 像素，返回前景蒙版；始终返回，不抛异常。
  Future<MaskData?> segment(Uint8List bgra, int width, int height) async {
    try {
      return _segment(width, height, bgra);
    } catch (_) {
      return null;
    }
  }

  MaskData? _segment(int w, int h, Uint8List bgra) {
    if (w < 8 || h < 8 || bgra.length < w * h * 4) return null;

    // BGRA -> RGB 采样（每 2px 取样，降低计算量）
    final step = w > 600 ? 2 : 1;
    final sw = (w / step).round();
    final sh = (h / step).round();
    final rgb = List<List<int>>.generate(sh, (_) => List<int>.filled(sw * 3, 0));
    for (var y = 0; y < sh; y++) {
      for (var x = 0; x < sw; x++) {
        final i = ((y * step) * w + x * step) * 4;
        rgb[y][x * 3] = bgra[i + 2];
        rgb[y][x * 3 + 1] = bgra[i + 1];
        rgb[y][x * 3 + 2] = bgra[i];
      }
    }

    // 1) 前景模型：图像中央 50% 区域的像素作为前景样本。
    final fgSamples = <List<int>>[];
    final bgSamples = <List<int>>[];
    for (var y = 0; y < sh; y++) {
      for (var x = 0; x < sw; x++) {
        final c = [rgb[y][x * 3], rgb[y][x * 3 + 1], rgb[y][x * 3 + 2]];
        final nx = x / sw;
        final ny = y / sh;
        if (nx > 0.25 && nx < 0.75 && ny > 0.15 && ny < 0.85) {
          fgSamples.add(c);
        } else if (nx < 0.12 || nx > 0.88 || ny < 0.1) {
          bgSamples.add(c);
        }
      }
    }
    if (fgSamples.isEmpty) return null;
    if (bgSamples.isEmpty) {
      // 没有明显背景样本：用四条边的像素兜底。
      for (var x = 0; x < sw; x++) {
        bgSamples.add([rgb[0][x * 3], rgb[0][x * 3 + 1], rgb[0][x * 3 + 2]]);
        bgSamples.add([rgb[sh - 1][x * 3], rgb[sh - 1][x * 3 + 1], rgb[sh - 1][x * 3 + 2]]);
      }
    }

    final fgMean = _mean(fgSamples);
    final bgMean = _mean(bgSamples);
    final fgVar = _variance(fgSamples, fgMean);
    final bgVar = _variance(bgSamples, bgMean);

    // 2) 逐像素算色距比 + 中心椭圆先验，生成软蒙版。
    final conf = Float32List(w * h);
    final invFg = 1 / math.max(fgVar, 1);
    final invBg = 1 / math.max(bgVar, 1);
    for (var y = 0; y < h; y++) {
      final sy = (y / step).round().clamp(0, sh - 1);
      for (var x = 0; x < w; x++) {
        final sx = (x / step).round().clamp(0, sw - 1);
        final r = rgb[sy][sx * 3].toDouble();
        final g = rgb[sy][sx * 3 + 1].toDouble();
        final b = rgb[sy][sx * 3 + 2].toDouble();
        final df = ((r - fgMean[0]) * (r - fgMean[0]) +
                    (g - fgMean[1]) * (g - fgMean[1]) +
                    (b - fgMean[2]) * (b - fgMean[2])) * invFg;
        final db = ((r - bgMean[0]) * (r - bgMean[0]) +
                    (g - bgMean[1]) * (g - bgMean[1]) +
                    (b - bgMean[2]) * (b - bgMean[2])) * invBg;
        // 距离比 -> 前景概率（df 越小、db 越大越可能是前景）
        final ratio = df / (df + db + 1e-6);
        var p = (1 - ratio).clamp(0.0, 1.0);

        // 中心椭圆先验：中央区域更可能是人像，边缘更可能是背景。
        final nx = (x / w - 0.5) / 0.34;
        final ny = (y / h - 0.5) / 0.42;
        final ellipse = nx * nx + ny * ny;
        final prior = (1 - ellipse * 0.55).clamp(0.0, 1.0);
        p = (p * 0.65 + prior * 0.35).clamp(0.0, 1.0);

        conf[y * w + x] = p;
      }
    }
    return MaskData(w, h, conf);
  }

  List<double> _mean(List<List<int>> s) {
    var r = 0.0, g = 0.0, b = 0.0;
    for (final c in s) {
      r += c[0];
      g += c[1];
      b += c[2];
    }
    final n = s.length.toDouble();
    return [r / n, g / n, b / n];
  }

  double _variance(List<List<int>> s, List<double> mean) {
    var v = 0.0;
    for (final c in s) {
      v += (c[0] - mean[0]) * (c[0] - mean[0]) +
           (c[1] - mean[1]) * (c[1] - mean[1]) +
           (c[2] - mean[2]) * (c[2] - mean[2]);
    }
    return v / s.length;
  }
}
