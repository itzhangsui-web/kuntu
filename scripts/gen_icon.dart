// 生成「困图」原创 App 图标与启动图。纯 Dart + image 包，无外部依赖。
// 运行：dart run scripts/gen_icon.dart
import 'dart:io';
import 'package:image/image.dart' as img;

const cA = <int>[124, 92, 252]; // #7C5CFC
const cB = <int>[74, 144, 255]; // #4A90FF

img.Image makeIcon(int s) {
  final c = img.Image(width: s, height: s);

  // 圆角方形紫蓝渐变底
  final rad = s * 0.225;
  final cr = s * 0.235;
  for (var y = 0; y < s; y++) {
    for (var x = 0; x < s; x++) {
      final nx = x < cr ? cr : (x > s - cr ? s - cr : x);
      final ny = y < cr ? cr : (y > s - cr ? s - cr : y);
      if ((x - nx) * (x - nx) + (y - ny) * (y - ny) > rad * rad) continue;
      final u = ((x / s) * 0.5 + (y / s) * 0.85).clamp(0.0, 1.0);
      c.setPixelRgba(
        x, y,
        (cA[0] * (1 - u) + cB[0] * u).round(),
        (cA[1] * (1 - u) + cB[1] * u).round(),
        (cA[2] * (1 - u) + cB[2] * u).round(),
        255,
      );
    }
  }

  void white(int x, int y) {
    if (x >= 0 && x < s && y >= 0 && y < s) c.setPixelRgba(x, y, 255, 255, 255, 255);
  }

  void rect(int x0, int y0, int x1, int y1) {
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        white(x, y);
      }
    }
  }

  // 相框：白色描边矩形（中间留空露出渐变）
  final T = (s * 0.055).round();
  final L = (s * 0.27).round();
  final R = (s * 0.73).round();
  final top = (s * 0.25).round();
  final B = (s * 0.75).round();
  rect(L, top, R, top + T);
  rect(L, B - T, R, B);
  rect(L, top, L + T, B);
  rect(R - T, top, R, B);

  // 四角星闪光（菱形 + 中心十字），置中
  final cx = s / 2;
  final cy = s / 2;
  final starR = s * 0.145;
  for (var y = 0; y < s; y++) {
    for (var x = 0; x < s; x++) {
      final dx = (x - cx).abs();
      final dy = (y - cy).abs();
      if (dx + dy < starR) white(x, y);
    }
  }
  rect((cx - starR * 1.5).round(), (cy - T / 2).round(),
      (cx + starR * 1.5).round(), (cy + T / 2).round());
  rect((cx - T / 2).round(), (cy - starR * 1.5).round(),
      (cx + T / 2).round(), (cy + starR * 1.5).round());

  return c;
}

void main() {
  final out = Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset');
  final sizes = <String, int>{
    'Icon-App-20x20@1x.png': 20,
    'Icon-App-20x20@2x.png': 40,
    'Icon-App-20x20@3x.png': 60,
    'Icon-App-29x29@1x.png': 29,
    'Icon-App-29x29@2x.png': 58,
    'Icon-App-29x29@3x.png': 87,
    'Icon-App-40x40@1x.png': 40,
    'Icon-App-40x40@2x.png': 80,
    'Icon-App-40x40@3x.png': 120,
    'Icon-App-60x60@2x.png': 120,
    'Icon-App-60x60@3x.png': 180,
    'Icon-App-76x76@1x.png': 76,
    'Icon-App-76x76@2x.png': 152,
    'Icon-App-83.5x83.5@2x.png': 167,
    'Icon-App-1024x1024@1x.png': 1024,
  };
  final master = makeIcon(1024);
  for (final e in sizes.entries) {
    final scaled = e.value == 1024
        ? master
        : img.copyResize(master, width: e.value, height: e.value,
            interpolation: img.Interpolation.average);
    File('${out.path}/${e.key}').writeAsBytesSync(img.encodePng(scaled));
  }

  final launchDir = Directory('ios/Runner/Assets.xcassets/LaunchImage.imageset');
  for (final e in <String, int>{
    'LaunchImage.png': 168,
    'LaunchImage@2x.png': 336,
    'LaunchImage@3x.png': 504,
  }.entries) {
    final w = e.value;
    final h = (w * 185 / 168).round();
    final canvas = img.Image(width: w, height: h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        canvas.setPixelRgba(x, y, 14, 14, 18, 255);
      }
    }
    final side = (w * 0.62).round();
    final icon = img.copyResize(master, width: side, height: side);
    img.compositeImage(canvas, icon,
        dstX: (w - side) ~/ 2, dstY: (h - side) ~/ 2);
    File('${launchDir.path}/${e.key}').writeAsBytesSync(img.encodePng(canvas));
  }
  stderr.writeln('图标与启动图生成完成');
}
