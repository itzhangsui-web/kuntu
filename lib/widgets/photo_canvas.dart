import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import '../models/editor_state.dart';

/// 图片预览画布：显示处理结果的 ui.Image，叠加可拖拽的贴纸/文字图层，支持消除笔触摸。
class PhotoCanvas extends StatefulWidget {
  final String activeTool;
  const PhotoCanvas({super.key, required this.activeTool});

  @override
  State<PhotoCanvas> createState() => _PhotoCanvasState();
}

class _PhotoCanvasState extends State<PhotoCanvas> {
  ui.Image? _uiImage;
  final GlobalKey _canvasKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _render();
  }

  Future<void> _render() async {
    final result = context.read<EditorState>().result;
    if (result == null) return;
    final bytes = img.encodePng(result);
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    if (mounted) setState(() => _uiImage = frame.image);
  }

  void _handleTap(TapDownDetails details, EditorState state) {
    if (widget.activeTool == 'erase') {
      final box = _canvasKey.currentContext!.findRenderObject() as RenderBox;
      final local = box.globalToLocal(details.globalPosition);
      final size = box.size;
      final px = local.dx / size.width * (state.result?.width ?? 1);
      final py = local.dy / size.height * (state.result?.height ?? 1);
      state.addErase(math.Point(px, py));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EditorState>(
      builder: (context, state, _) {
        // 监听 result 变化重绘
        _renderIfNeeded(state);
        if (state.busy || _uiImage == null) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF7C5CFC)),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final imgW = _uiImage!.width;
            final imgH = _uiImage!.height;
            final scale = math.min(
              constraints.maxWidth / imgW,
              constraints.maxHeight / imgH,
            );
            final dispW = imgW * scale;
            final dispH = imgH * scale;

            return Center(
              child: GestureDetector(
                onTapDown: (d) => _handleTap(d, state),
                child: Container(
                  key: _canvasKey,
                  width: dispW,
                  height: dispH,
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      RawImage(
                        image: _uiImage,
                        width: dispW,
                        height: dispH,
                        fit: BoxFit.fill,
                      ),
                      ...state.layers.map((layer) => _buildLayer(layer, state, dispW, dispH)),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  img.Image? _lastResult;
  void _renderIfNeeded(EditorState state) {
    if (state.result != _lastResult) {
      _lastResult = state.result;
      _render();
    }
  }

  Widget _buildLayer(OverlayLayer layer, EditorState state, double w, double h) {
    final left = (layer.x + 0.5) * w - 40 * layer.scale;
    final top = (layer.y + 0.5) * h - 24 * layer.scale;
    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        onPanUpdate: (d) {
          final dx = d.delta.dx / w;
          final dy = d.delta.dy / h;
          state.updateLayer(layer.id,
              layer.copyWith(x: layer.x + dx, y: layer.y + dy));
        },
        onDoubleTap: () => state.removeLayer(layer.id),
        child: Transform.rotate(
          angle: layer.rotation,
          child: Text(
            layer.text,
            style: TextStyle(
              fontSize: (layer.isText ? 32 : 44) * layer.scale,
              color: Color(layer.colorValue),
              shadows: const [
                Shadow(offset: Offset(1, 1), blurRadius: 4, color: Colors.black54),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
