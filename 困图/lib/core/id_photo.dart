import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'segmentation.dart';

/// 证件照规格（300dpi 像素尺寸）。
class IdPhotoSpec {
  final String id;
  final String name;
  final int widthPx;
  final int heightPx;

  const IdPhotoSpec(this.id, this.name, this.widthPx, this.heightPx);

  double get aspect => widthPx / heightPx;
}

const List<IdPhotoSpec> kIdPhotoSpecs = [
  IdPhotoSpec('one', '一寸 25×35', 295, 413),
  IdPhotoSpec('one_small', '小一寸 22×32', 260, 378),
  IdPhotoSpec('one_big', '大一寸 33×48', 390, 567),
  IdPhotoSpec('two', '二寸 35×49', 413, 579),
  IdPhotoSpec('two_small', '小二寸 35×45', 413, 531),
  IdPhotoSpec('passport', '护照 33×48', 390, 567),
  IdPhotoSpec('visa_us', '美签 51×51', 600, 600),
];

IdPhotoSpec? findIdSpec(String? id) {
  if (id == null) return null;
  for (final s in kIdPhotoSpecs) {
    if (s.id == id) return s;
  }
  return null;
}

/// 证件照底色（top 主色，bottom 可选渐变底）。
class IdBackground {
  final String id;
  final String name;
  final int top;
  final int bottom;

  const IdBackground(this.id, this.name, this.top, this.bottom);
}

const List<IdBackground> kIdBackgrounds = [
  IdBackground('white', '白底', 0xFFFFFFFF, 0xFFFFFFFF),
  IdBackground('blue', '蓝底', 0xFF438EDB, 0xFF438EDB),
  IdBackground('red', '红底', 0xFFD9001B, 0xFFD9001B),
  IdBackground('gray', '灰底', 0xFFEDEDED, 0xFFEDEDED),
  IdBackground('lightblue', '浅蓝', 0xFFB7D9F5, 0xFFB7D9F5),
  IdBackground('gradient', '渐变蓝', 0xFFE8F2FC, 0xFF7FB2E5),
];

IdBackground? findIdBackground(String? id) {
  if (id == null) return null;
  for (final b in kIdBackgrounds) {
    if (b.id == id) return b;
  }
  return null;
}

/// 把前景（人像）合成到指定底色上。mask 尺寸可以与图像不同（双线性采样）。
img.Image compositeOnBackground(
  img.Image image,
  Float32List mask,
  int maskW,
  int maskH,
  int topColor,
  int bottomColor,
) {
  final w = image.width;
  final h = image.height;
  final out = img.Image(width: w, height: h);
  final topR = (topColor >> 16) & 0xFF, topG = (topColor >> 8) & 0xFF, topB = topColor & 0xFF;
  final botR = (bottomColor >> 16) & 0xFF, botG = (bottomColor >> 8) & 0xFF, botB = bottomColor & 0xFF;

  double sampleMask(double x, double y) {
    final fx = (x / w * maskW - 0.5).clamp(0.0, (maskW - 1).toDouble());
    final fy = (y / h * maskH - 0.5).clamp(0.0, (maskH - 1).toDouble());
    final x0 = fx.floor(), y0 = fy.floor();
    final x1 = (x0 + 1).clamp(0, maskW - 1), y1 = (y0 + 1).clamp(0, maskH - 1);
    final dx = fx - x0, dy = fy - y0;
    final v00 = mask[y0 * maskW + x0];
    final v10 = mask[y0 * maskW + x1];
    final v01 = mask[y1 * maskW + x0];
    final v11 = mask[y1 * maskW + x1];
    return (v00 * (1 - dx) + v10 * dx) * (1 - dy) + (v01 * (1 - dx) + v11 * dx) * dy;
  }

  for (int y = 0; y < h; y++) {
    final t = h <= 1 ? 0.0 : y / (h - 1);
    final bgR = topR + (botR - topR) * t;
    final bgG = topG + (botG - topG) * t;
    final bgB = topB + (botB - topB) * t;
    for (int x = 0; x < w; x++) {
      final raw = sampleMask(x.toDouble(), y.toDouble());
      // 收缩边界（去掉半透明灰边）：置信度 0.35 以下当背景，0.85 以上当人像
      final a = ((raw - 0.30) / 0.55).clamp(0.0, 1.0);
      final p = image.getPixel(x, y);
      final r = p.r * a + bgR * (1 - a);
      final g = p.g * a + bgG * (1 - a);
      final b = p.b * a + bgB * (1 - a);
      out.setPixelRgb(x, y, r.round(), g.round(), b.round());
    }
  }
  return out;
}

/// 居中裁剪到指定宽高比。
img.Image cropToAspect(img.Image src, double aspect) {
  final w = src.width, h = src.height;
  final cur = w / h;
  int cw, ch;
  if (cur > aspect) {
    ch = h;
    cw = (h * aspect).round();
  } else {
    cw = w;
    ch = (w / aspect).round();
  }
  if (cw == w && ch == h) return src;
  return img.copyCrop(src,
      x: (w - cw) ~/ 2, y: (h - ch) ~/ 2, width: cw, height: ch);
}

/// 缩放到证件照规格像素尺寸。
img.Image resizeToSpec(img.Image src, IdPhotoSpec spec) {
  if (src.width == spec.widthPx && src.height == spec.heightPx) return src;
  return img.copyResize(src,
      width: spec.widthPx,
      height: spec.heightPx,
      interpolation: img.Interpolation.cubic);
}

/// 6 寸相纸排版（1800×1200），自动排满并加裁切线。
img.Image makePrintSheet(img.Image photo,
    {int paperW = 1800, int paperH = 1200, int gap = 28, int margin = 40}) {
  final sheet = img.Image(width: paperW, height: paperH);
  img.fill(sheet, color: img.ColorRgb8(255, 255, 255));
  final availW = paperW - margin * 2;
  final availH = paperH - margin * 2;
  final cols = ((availW + gap) / (photo.width + gap)).floor().clamp(1, 20);
  final rows = ((availH + gap) / (photo.height + gap)).floor().clamp(1, 20);
  final totalW = cols * photo.width + (cols - 1) * gap;
  final totalH = rows * photo.height + (rows - 1) * gap;
  final startX = (paperW - totalW) ~/ 2;
  final startY = (paperH - totalH) ~/ 2;
  final line = img.ColorRgb8(210, 210, 210);
  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      final x = startX + c * (photo.width + gap);
      final y = startY + r * (photo.height + gap);
      img.compositeImage(sheet, photo, dstX: x, dstY: y);
      // 裁切角标
      _drawHLine(sheet, x - 6, x + photo.width + 6, y - gap ~/ 2, line);
      _drawHLine(sheet, x - 6, x + photo.width + 6, y + photo.height + gap ~/ 2, line);
      _drawVLine(sheet, x - gap ~/ 2, y - 6, y + photo.height + 6, line);
      _drawVLine(sheet, x + photo.width + gap ~/ 2, y - 6, y + photo.height + 6, line);
    }
  }
  return sheet;
}

void _drawHLine(img.Image im, int x0, int x1, int y, img.Color c) {
  if (y < 0 || y >= im.height) return;
  for (int x = x0.clamp(0, im.width - 1); x <= x1.clamp(0, im.width - 1); x++) {
    im.setPixelRgb(x, y, c.r, c.g, c.b);
  }
}

void _drawVLine(img.Image im, int x, int y0, int y1, img.Color c) {
  if (x < 0 || x >= im.width) return;
  for (int y = y0.clamp(0, im.height - 1); y <= y1.clamp(0, im.height - 1); y++) {
    im.setPixelRgb(x, y, c.r, c.g, c.b);
  }
}

/// 对整张图做前景分割并换底（在主 isolate 调平台通道，合成在 isolate）。
Future<img.Image?> replaceBackground(
    img.Image image, int topColor, int bottomColor) async {
  final raw = image.getBytes(order: img.ChannelOrder.bgra, alpha: 255);
  final mask = await SegmentationService().segment(raw, image.width, image.height);
  if (mask == null) return null;
  return compute(_compositeTask, _BgTask(
    jpg: img.encodeJpg(image, quality: 95),
    mask: mask.confidences,
    maskW: mask.width,
    maskH: mask.height,
    top: topColor,
    bottom: bottomColor,
  ));
}

class _BgTask {
  final Uint8List jpg;
  final Float32List mask;
  final int maskW;
  final int maskH;
  final int top;
  final int bottom;
  const _BgTask({
    required this.jpg,
    required this.mask,
    required this.maskW,
    required this.maskH,
    required this.top,
    required this.bottom,
  });
}

img.Image _compositeTask(_BgTask t) {
  final img.Image? decoded = img.decodeImage(t.jpg);
  if (decoded == null) throw Exception('decode failed');
  return compositeOnBackground(
      decoded, t.mask, t.maskW, t.maskH, t.top, t.bottom);
}
