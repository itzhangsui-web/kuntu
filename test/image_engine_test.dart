import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photo_editor/core/id_photo.dart';
import 'package:photo_editor/core/image_engine.dart';

void main() {
  img.Image solid(int w, int h, int r, int g, int b) {
    final im = img.Image(width: w, height: h);
    for (final p in im) {
      p
        ..r = r
        ..g = g
        ..b = b;
    }
    return im;
  }

  test('stretchHeight 增加高度且宽度不变', () {
    final src = solid(100, 200, 120, 80, 60);
    final out = ImageEngine.stretchHeight(src, 100);
    expect(out.width, 100);
    expect(out.height, greaterThan(src.height));
  });

  test('cropToAspect 居中裁剪到目标比例', () {
    final src = solid(200, 100, 0, 0, 0);
    final out = cropToAspect(src, 1.0);
    expect(out.width, 100);
    expect(out.height, 100);
  });

  test('replaceBackground 合成：全前景保留原色，全背景变底色', () {
    final src = solid(4, 4, 200, 10, 10);
    final fgMask = Float32List(16)..fillRange(0, 16, 1.0);
    final fg = compositeOnBackground(src, fgMask, 4, 4, 0xFF438EDB, 0xFF438EDB);
    expect(fg.getPixel(0, 0).r, 200);

    final bgMask = Float32List(16); // 全 0
    final bg = compositeOnBackground(src, bgMask, 4, 4, 0xFF438EDB, 0xFF438EDB);
    final p = bg.getPixel(0, 0);
    expect(p.r, 0x43);
    expect(p.g, 0x8E);
    expect(p.b, 0xDB);
  });

  test('resizeToSpec 输出规定像素尺寸', () {
    final spec = kIdPhotoSpecs.first;
    final src = solid(120, 160, 255, 255, 255);
    final out = resizeToSpec(src, spec);
    expect(out.width, spec.widthPx);
    expect(out.height, spec.heightPx);
  });

  test('makePrintSheet 输出 6 寸相纸尺寸', () {
    final photo = solid(295, 413, 255, 255, 255);
    final sheet = makePrintSheet(photo);
    expect(sheet.width, 1800);
    expect(sheet.height, 1200);
  });
}
