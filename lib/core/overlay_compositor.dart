import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart'
    show TextPainter, TextSpan, TextStyle, TextDirection;
import '../models/editor_state.dart';

/// 把贴纸/文字图层合成到已处理的底图上，输出完整分辨率 PNG。
/// [baseBytes] 可为 JPG/PNG；[outWidth]/[outHeight] 为目标像素尺寸；
/// [previewWidth] 为预览时底图的显示宽度，用于保持图层相对比例一致。
Future<Uint8List?> compositeOverlays({
  required Uint8List baseBytes,
  required List<OverlayLayer> layers,
  required int outWidth,
  required int outHeight,
  required double previewWidth,
}) async {
  if (layers.isEmpty) return null;
  try {
    final codec = await ui.instantiateImageCodec(baseBytes);
    final frame = await codec.getNextFrame();
    final base = frame.image;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImage(base, ui.Offset.zero, ui.Paint());

    final scaleFactor = outWidth / (previewWidth == 0 ? outWidth.toDouble() : previewWidth);

    for (final layer in layers) {
      final fontSize = (layer.isText ? 32 : 44) * layer.scale * scaleFactor;
      final painter = TextPainter(
        text: TextSpan(
          text: layer.text,
          style: TextStyle(
            color: ui.Color(layer.colorValue),
            fontSize: fontSize,
            shadows: [
              ui.Shadow(
                color: const ui.Color(0x88000000),
                blurRadius: 4 * scaleFactor,
                offset: ui.Offset(1, 1) * scaleFactor,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: null,
      );
      painter.layout();

      canvas.save();
      canvas.translate(
        (layer.x + 0.5) * outWidth - painter.width / 2,
        (layer.y + 0.5) * outHeight - painter.height / 2,
      );
      canvas.rotate(layer.rotation);
      painter.paint(canvas, ui.Offset.zero);
      canvas.restore();
    }

    final picture = recorder.endRecording();
    final composed = await picture.toImage(outWidth, outHeight);
    final byteData =
        await composed.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}
