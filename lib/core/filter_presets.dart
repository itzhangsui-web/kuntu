import 'package:image/image.dart' as img;

/// 滤镜预设：通过颜色矩阵 + 亮度/对比/饱和偏移实现。
class FilterPreset {
  final String id;
  final String name;
  final double brightness; // -1..1
  final double contrast; // -1..1
  final double saturation; // -1..1
  final double warmth; // -1..1 (>0 偏暖)
  final double highlights; // -1..1
  final double shadows; // -1..1
  final double fade; // 0..1 褪色/灰阶叠加

  const FilterPreset({
    required this.id,
    required this.name,
    this.brightness = 0,
    this.contrast = 0,
    this.saturation = 0,
    this.warmth = 0,
    this.highlights = 0,
    this.shadows = 0,
    this.fade = 0,
  });
}

const List<FilterPreset> kFilters = [
  FilterPreset(id: 'none', name: '原图'),
  FilterPreset(id: 'clear', name: '清透', brightness: 0.05, contrast: 0.08, saturation: 0.12, highlights: 0.06),
  FilterPreset(id: 'warm', name: '暖阳', brightness: 0.04, warmth: 0.28, saturation: 0.06, shadows: 0.05),
  FilterPreset(id: 'cool', name: '冷调', warmth: -0.26, contrast: 0.05, saturation: -0.03),
  FilterPreset(id: 'film', name: '胶片', contrast: 0.12, saturation: -0.12, warmth: 0.12, fade: 0.18, shadows: 0.08),
  FilterPreset(id: 'mono', name: '黑白', saturation: -1.0, contrast: 0.14),
  FilterPreset(id: 'vintage', name: '复古', warmth: 0.2, saturation: -0.18, fade: 0.24, shadows: 0.1),
  FilterPreset(id: 'vivid', name: '鲜艳', saturation: 0.35, contrast: 0.16, brightness: 0.03),
  FilterPreset(id: 'soft', name: '柔光', brightness: 0.08, contrast: -0.1, warmth: 0.08, fade: 0.1),
  FilterPreset(id: 'night', name: '夜景', brightness: -0.06, contrast: 0.22, saturation: -0.05, shadows: -0.12),
  FilterPreset(id: 'island', name: '海岛', brightness: 0.07, contrast: 0.07, saturation: 0.22, highlights: 0.08, shadows: 0.06),
  FilterPreset(id: 'sunset', name: '落日', warmth: 0.34, saturation: 0.16, contrast: 0.08, shadows: -0.04),
  FilterPreset(id: 'forest', name: '森系', brightness: 0.04, contrast: 0.06, warmth: -0.12, saturation: -0.04, shadows: 0.08, fade: 0.08),
  FilterPreset(id: 'snow', name: '雪景', brightness: 0.1, contrast: 0.06, warmth: -0.2, saturation: 0.05),
  FilterPreset(id: 'japan', name: '日系', brightness: 0.1, contrast: -0.08, saturation: -0.12, warmth: 0.1, fade: 0.12),
];

FilterPreset? findFilter(String id) {
  for (final f in kFilters) {
    if (f.id == id) return f;
  }
  return null;
}

/// 把滤镜效果作用到图像（原地修改）。
void applyFilter(img.Image image, FilterPreset f) {
  if (f.id == 'none') return;
  for (final p in image) {
    double r = p.r.toDouble();
    double g = p.g.toDouble();
    double b = p.b.toDouble();

    // 亮度
    if (f.brightness != 0) {
      final d = f.brightness * 90;
      r += d;
      g += d;
      b += d;
    }
    // 对比度 (以 128 为中心)
    if (f.contrast != 0) {
      final c = 1 + f.contrast;
      r = (r - 128) * c + 128;
      g = (g - 128) * c + 128;
      b = (b - 128) * c + 128;
    }
    // 饱和度
    if (f.saturation != 0) {
      final lum = 0.299 * r + 0.587 * g + 0.114 * b;
      final s = 1 + f.saturation;
      r = lum + (r - lum) * s;
      g = lum + (g - lum) * s;
      b = lum + (b - lum) * s;
    }
    // 色温
    if (f.warmth != 0) {
      r += f.warmth * 40;
      b -= f.warmth * 40;
    }
    // 高光 / 阴影
    if (f.highlights != 0) {
      final l = 0.299 * r + 0.587 * g + 0.114 * b;
      final mask = (l / 255) * (l / 255);
      final d = f.highlights * 60 * mask;
      r += d;
      g += d;
      b += d;
    }
    if (f.shadows != 0) {
      final l = 0.299 * r + 0.587 * g + 0.114 * b;
      final mask = (1 - l / 255) * (1 - l / 255);
      final d = f.shadows * 60 * mask;
      r += d;
      g += d;
      b += d;
    }
    // 褪色：向中灰靠拢
    if (f.fade > 0) {
      r = r + (150 - r) * f.fade * 0.5;
      g = g + (150 - g) * f.fade * 0.5;
      b = b + (150 - b) * f.fade * 0.5;
    }

    p
      ..r = r.clamp(0, 255).round()
      ..g = g.clamp(0, 255).round()
      ..b = b.clamp(0, 255).round();
  }
}
