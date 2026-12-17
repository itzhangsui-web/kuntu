import 'dart:math' as math;
import 'package:image/image.dart' as img;

/// 手动调节参数，取值范围 -100..100（锐化 0..100）。
class AdjustParams {
  final double brightness;
  final double contrast;
  final double saturation;
  final double warmth;
  final double exposure;
  final double highlights;
  final double shadows;
  final double sharpness;

  const AdjustParams({
    this.brightness = 0,
    this.contrast = 0,
    this.saturation = 0,
    this.warmth = 0,
    this.exposure = 0,
    this.highlights = 0,
    this.shadows = 0,
    this.sharpness = 0,
  });

  AdjustParams copyWith({
    double? brightness,
    double? contrast,
    double? saturation,
    double? warmth,
    double? exposure,
    double? highlights,
    double? shadows,
    double? sharpness,
  }) {
    return AdjustParams(
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      warmth: warmth ?? this.warmth,
      exposure: exposure ?? this.exposure,
      highlights: highlights ?? this.highlights,
      shadows: shadows ?? this.shadows,
      sharpness: sharpness ?? this.sharpness,
    );
  }

  bool get isDefault =>
      brightness == 0 &&
      contrast == 0 &&
      saturation == 0 &&
      warmth == 0 &&
      exposure == 0 &&
      highlights == 0 &&
      shadows == 0 &&
      sharpness == 0;
}

/// 人像美颜参数，全部 0..100。
class BeautyParams {
  final double smooth; // 磨皮
  final double whiten; // 美白
  final double ruddy; // 红润
  final double thinFace; // 瘦脸
  final double eyeEnlarge; // 大眼
  final double noseSlim; // 瘦鼻

  const BeautyParams({
    this.smooth = 0,
    this.whiten = 0,
    this.ruddy = 0,
    this.thinFace = 0,
    this.eyeEnlarge = 0,
    this.noseSlim = 0,
  });

  BeautyParams copyWith({
    double? smooth,
    double? whiten,
    double? ruddy,
    double? thinFace,
    double? eyeEnlarge,
    double? noseSlim,
  }) {
    return BeautyParams(
      smooth: smooth ?? this.smooth,
      whiten: whiten ?? this.whiten,
      ruddy: ruddy ?? this.ruddy,
      thinFace: thinFace ?? this.thinFace,
      eyeEnlarge: eyeEnlarge ?? this.eyeEnlarge,
      noseSlim: noseSlim ?? this.noseSlim,
    );
  }

  bool get isDefault =>
      smooth == 0 &&
      whiten == 0 &&
      ruddy == 0 &&
      thinFace == 0 &&
      eyeEnlarge == 0 &&
      noseSlim == 0;
}

/// 人脸关键点（相对原图像素坐标）。
class FacePoints {
  final math.Point<double>? leftEye;
  final math.Point<double>? rightEye;
  final math.Point<double>? leftCheek;
  final math.Point<double>? rightCheek;
  final math.Point<double>? nose;
  final math.Point<double>? mouth;
  final double width; // 脸宽（像素），用于确定变形半径

  const FacePoints({
    this.leftEye,
    this.rightEye,
    this.leftCheek,
    this.rightCheek,
    this.nose,
    this.mouth,
    required this.width,
  });
}

/// 核心图像处理引擎。所有方法对传入的 img.Image 原地或返回新图。
class ImageEngine {
  /// 手动调节（亮度/对比/饱和/色温/曝光/高光/阴影）。
  static void adjust(img.Image image, AdjustParams p) {
    if (p.isDefault) return;
    final b = p.brightness / 100 * 80;
    final c = 1 + p.contrast / 100 * 0.9;
    final s = 1 + p.saturation / 100;
    final w = p.warmth / 100 * 45;
    final ev = math.pow(2, p.exposure / 100 * 1.5).toDouble();

    for (final px in image) {
      double r = px.r * ev + b + w;
      double g = px.g * ev + b;
      double bl = px.b * ev + b - w;

      r = (r - 128) * c + 128;
      g = (g - 128) * c + 128;
      bl = (bl - 128) * c + 128;

      final lum = 0.299 * r + 0.587 * g + 0.114 * bl;
      r = lum + (r - lum) * s;
      g = lum + (g - lum) * s;
      bl = lum + (bl - lum) * s;

      if (p.highlights != 0) {
        final mask = math.pow(lum / 255, 2).toDouble();
        final d = p.highlights / 100 * 70 * mask;
        r += d;
        g += d;
        bl += d;
      }
      if (p.shadows != 0) {
        final mask = math.pow(1 - lum / 255, 2).toDouble();
        final d = p.shadows / 100 * 70 * mask;
        r += d;
        g += d;
        bl += d;
      }

      px
        ..r = r.clamp(0, 255).round()
        ..g = g.clamp(0, 255).round()
        ..b = bl.clamp(0, 255).round();
    }
  }

  /// 锐化（unsharp mask 简化版）。
  static void sharpen(img.Image src, double amount) {
    if (amount <= 0) return;
    final k = amount / 100 * 1.2;
    final copy = img.Image.from(src);
    final w = src.width;
    final h = src.height;
    for (int y = 1; y < h - 1; y++) {
      for (int x = 1; x < w - 1; x++) {
        final p = src.getPixel(x, y);
        final up = copy.getPixel(x, y - 1);
        final down = copy.getPixel(x, y + 1);
        final left = copy.getPixel(x - 1, y);
        final right = copy.getPixel(x + 1, y);
        final center = copy.getPixel(x, y);
        p
          ..r = (center.r + k * (center.r - (up.r + down.r + left.r + right.r) / 4)).clamp(0, 255).round()
          ..g = (center.g + k * (center.g - (up.g + down.g + left.g + right.g) / 4)).clamp(0, 255).round()
          ..b = (center.b + k * (center.b - (up.b + down.b + left.b + right.b) / 4)).clamp(0, 255).round();
      }
    }
  }

  /// 磨皮：双边滤波近似（保边平滑）。radius 建议 2..8。
  static void smoothSkin(img.Image src, double strength) {
    if (strength <= 0) return;
    final radius = (2 + strength / 100 * 6).round();
    final sigmaR = 30 + (1 - strength / 100) * 60; // 颜色差异越大权重越低
    final srcCopy = img.Image.from(src);
    final w = src.width;
    final h = src.height;

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final center = srcCopy.getPixel(x, y);
        double sr = 0, sg = 0, sb = 0, weightSum = 0;
        for (int dy = -radius; dy <= radius; dy++) {
          final ny = y + dy;
          if (ny < 0 || ny >= h) continue;
          for (int dx = -radius; dx <= radius; dx++) {
            final nx = x + dx;
            if (nx < 0 || nx >= w) continue;
            final p = srcCopy.getPixel(nx, ny);
            final dist2 = dx * dx + dy * dy;
            final colorDist =
                (p.r - center.r).abs() + (p.g - center.g).abs() + (p.b - center.b).abs();
            final weight = math.exp(-dist2 / (2.0 * radius * radius)) *
                math.exp(-colorDist / sigmaR);
            sr += p.r * weight;
            sg += p.g * weight;
            sb += p.b * weight;
            weightSum += weight;
          }
        }
        if (weightSum > 0) {
          final out = src.getPixel(x, y);
          final a = strength / 100;
          out
            ..r = (out.r * (1 - a) + (sr / weightSum) * a).round()
            ..g = (out.g * (1 - a) + (sg / weightSum) * a).round()
            ..b = (out.b * (1 - a) + (sb / weightSum) * a).round();
        }
      }
    }
  }

  /// 美白 + 红润：提亮肤色并增加血色。
  static void whiten(img.Image image, double whitenAmt, double ruddyAmt) {
    if (whitenAmt <= 0 && ruddyAmt <= 0) return;
    final wA = whitenAmt / 100;
    final rA = ruddyAmt / 100;
    for (final p in image) {
      final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      // 仅对中高亮度（肤色倾向）区域提亮，保护五官暗部
      final skinMask = (lum / 255).clamp(0.0, 1.0);
      double r = p.r.toDouble() + wA * (255 - p.r) * 0.45 * skinMask + rA * 18;
      double g = p.g.toDouble() + wA * (255 - p.g) * 0.5 * skinMask;
      double b = p.b.toDouble() + wA * (255 - p.b) * 0.4 * skinMask;
      p
        ..r = r.clamp(0, 255).round()
        ..g = g.clamp(0, 255).round()
        ..b = b.clamp(0, 255).round();
    }
  }

  /// 瘦脸：沿脸部轮廓关键点做局部网格内收（液化）。
  static void thinFace(img.Image src, FacePoints face, double strength) {
    if (strength <= 0 || face.leftCheek == null || face.rightCheek == null) return;
    final a = strength / 100 * 0.32; // 最大位移比例
    final radius = face.width * 0.42;
    final cx = ((face.leftCheek!.x + face.rightCheek!.x) / 2);
    _localWarp(src, [
      _WarpPoint(face.leftCheek!, cx, radius, a),
      _WarpPoint(face.rightCheek!, cx, radius, a),
    ]);
  }

  /// 大眼：以眼睛中心为圆心做局部径向放大。
  static void eyeEnlarge(img.Image src, FacePoints face, double strength) {
    if (strength <= 0 || face.leftEye == null || face.rightEye == null) return;
    final amount = strength / 100 * 0.35;
    final radius = face.width * 0.26;
    _radialExpand(src, face.leftEye!, radius, amount);
    _radialExpand(src, face.rightEye!, radius, amount);
  }

  /// 瘦鼻：把鼻翼向中线收紧。
  static void slimNose(img.Image src, FacePoints face, double strength) {
    if (strength <= 0 || face.nose == null) return;
    final amount = strength / 100 * 0.30;
    final radius = face.width * 0.17;
    final nose = face.nose!;
    final snapshot = img.Image.from(src);
    final w = src.width;
    final h = src.height;
    final x0 = (nose.x - radius).round().clamp(0, w - 1);
    final x1 = (nose.x + radius).round().clamp(0, w - 1);
    final y0 = (nose.y - radius).round().clamp(0, h - 1);
    final y1 = (nose.y + radius).round().clamp(0, h - 1);
    for (int y = y0; y <= y1; y++) {
      for (int x = x0; x <= x1; x++) {
        final dx = x - nose.x;
        final dy = y - nose.y;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d >= radius) continue;
        final falloff = math.pow(1 - d / radius, 2).toDouble();
        // 采样点向鼻子中线靠拢 → 鼻翼视觉收窄
        final sx = (x + (nose.x - x) * amount * 0.55 * falloff).round().clamp(0, w - 1);
        final sy = (y + (nose.y - y) * amount * 0.15 * falloff).round().clamp(0, h - 1);
        final out = src.getPixel(x, y);
        final p = snapshot.getPixel(sx, sy);
        out
          ..r = p.r
          ..g = p.g
          ..b = p.b;
      }
    }
  }

  /// 增身高 / 长腿：保持上半身（头部）不变，把下半身纵向拉伸，
  /// 输出图像高度随之增加，不裁掉脚部。amount 0..100（最高 +30% 高度）。
  static img.Image stretchHeight(img.Image src, double amount, {FacePoints? face}) {
    if (amount <= 0) return src;
    final h = src.height;
    final w = src.width;
    final grow = amount / 100 * 0.30;
    final newH = (h * (1 + grow)).round();
    // 分界点：嘴巴以下开始拉伸（保护五官与头部比例）
    double startY;
    if (face?.mouth != null) {
      startY = face!.mouth!.y + face.width * 0.55;
    } else {
      startY = h * 0.42;
    }
    if (startY < h * 0.22) startY = h * 0.22;
    if (startY > h * 0.62) startY = h * 0.62;
    final ratio = (h - startY) / (newH - startY);
    final out = img.Image(width: w, height: newH);

    for (int y = 0; y < newH; y++) {
      double sy;
      if (y < startY) {
        sy = y.toDouble();
      } else {
        sy = startY + (y - startY) * ratio;
      }
      if (sy > h - 1) sy = (h - 1).toDouble();
      final y0 = sy.floor();
      final y1 = (y0 + 1).clamp(0, h - 1);
      final fy = sy - y0;
      for (int x = 0; x < w; x++) {
        final p0 = src.getPixel(x, y0);
        final p1 = src.getPixel(x, y1);
        final r = p0.r * (1 - fy) + p1.r * fy;
        final g = p0.g * (1 - fy) + p1.g * fy;
        final b = p0.b * (1 - fy) + p1.b * fy;
        out.setPixelRgb(x, y, r.round(), g.round(), b.round());
      }
    }
    return out;
  }

  /// 局部网格内收：把靠近锚点的像素向 centerX 方向拉近。
  static void _localWarp(img.Image src, List<_WarpPoint> points) {
    final snapshot = img.Image.from(src);
    final w = src.width;
    final h = src.height;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        double shiftX = 0, shiftY = 0, totalW = 0;
        for (final wp in points) {
          final dx = x - wp.point.x;
          final dy = y - wp.point.y;
          final d = math.sqrt(dx * dx + dy * dy);
          if (d >= wp.radius) continue;
          final falloff = math.pow(1 - d / wp.radius, 2).toDouble();
          shiftX += (wp.centerX - x) * wp.amount * falloff;
          shiftY += dy * 0.12 * wp.amount * falloff; // 轻微纵向贴合
          totalW += falloff;
        }
        if (totalW == 0) continue;
        final sx = (x + shiftX).round().clamp(0, w - 1);
        final sy = (y + shiftY).round().clamp(0, h - 1);
        final out = src.getPixel(x, y);
        final sample = snapshot.getPixel(sx, sy);
        out
          ..r = sample.r
          ..g = sample.g
          ..b = sample.b;
      }
    }
  }

  /// 径向放大：采样点向圆心收缩，实现视觉放大。
  static void _radialExpand(
      img.Image src, math.Point<double> center, double radius, double amount) {
    final snapshot = img.Image.from(src);
    final w = src.width;
    final h = src.height;
    final x0 = (center.x - radius).round().clamp(0, w - 1);
    final x1 = (center.x + radius).round().clamp(0, w - 1);
    final y0 = (center.y - radius).round().clamp(0, h - 1);
    final y1 = (center.y + radius).round().clamp(0, h - 1);
    for (int y = y0; y <= y1; y++) {
      for (int x = x0; x <= x1; x++) {
        final dx = x - center.x;
        final dy = y - center.y;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d >= radius) continue;
        final factor = 1 - amount * math.pow(1 - d / radius, 2);
        final sx = (center.x + dx * factor).round().clamp(0, w - 1);
        final sy = (center.y + dy * factor).round().clamp(0, h - 1);
        final out = src.getPixel(x, y);
        final sample = snapshot.getPixel(sx, sy);
        out
          ..r = sample.r
          ..g = sample.g
          ..b = sample.b;
      }
    }
  }

  /// 消除笔：用周围环形区域的像素均值填充指定圆形区域。
  static void erase(img.Image src, math.Point<double> center, double radius) {
    final snapshot = img.Image.from(src);
    final w = src.width;
    final h = src.height;
    final r = radius.round();
    final ringStart = r;
    final ringEnd = (r * 2.0).round();
    for (int y = (center.y - ringEnd).round(); y <= (center.y + ringEnd).round(); y++) {
      for (int x = (center.x - ringEnd).round(); x <= (center.x + ringEnd).round(); x++) {
        final dx = x - center.x;
        final dy = y - center.y;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > r) continue;
        double sr = 0, sg = 0, sb = 0, count = 0;
        // 从右侧邻近区域采样（简单纹理延续）
        for (int k = ringStart; k <= ringEnd; k += 2) {
          final sx = (center.x + k).round().clamp(0, w - 1);
          final sy = y.round().clamp(0, h - 1);
          final p = snapshot.getPixel(sx, sy);
          sr += p.r;
          sg += p.g;
          sb += p.b;
          count++;
        }
        if (count == 0) continue;
        if (x < 0 || x >= w || y < 0 || y >= h) continue;
        final out = src.getPixel(x, y);
        out
          ..r = (sr / count).round()
          ..g = (sg / count).round()
          ..b = (sb / count).round();
      }
    }
  }

  /// 生成一张缩略图（用于实时预览加速）。
  static img.Image thumbnail(img.Image src, {int maxSize = 1200}) {
    if (src.width <= maxSize && src.height <= maxSize) return img.Image.from(src);
    return img.copyResize(src, width: src.width > src.height ? maxSize : -1,
        height: src.height > src.width ? maxSize : -1, interpolation: img.Interpolation.average);
  }
}

class _WarpPoint {
  final math.Point<double> point;
  final double centerX;
  final double radius;
  final double amount;
  const _WarpPoint(this.point, this.centerX, this.radius, this.amount);
}
