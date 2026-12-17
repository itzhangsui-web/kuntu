import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:provider/provider.dart';
import '../models/editor_state.dart';
import '../widgets/panels/adjust_panel.dart';
import '../widgets/panels/beauty_panel.dart';
import '../widgets/panels/crop_panel.dart';
import '../widgets/panels/erase_panel.dart';
import '../widgets/panels/filter_panel.dart';
import '../widgets/panels/id_photo_panel.dart';
import '../widgets/panels/sticker_panel.dart';
import '../widgets/panels/text_panel.dart';
import '../widgets/photo_canvas.dart';

const List<Map<String, String>> kTools = [
  {'id': 'beauty', 'label': '人像'},
  {'id': 'idphoto', 'label': '证件照'},
  {'id': 'filter', 'label': '滤镜'},
  {'id': 'adjust', 'label': '调节'},
  {'id': 'crop', 'label': '裁剪'},
  {'id': 'sticker', 'label': '贴纸'},
  {'id': 'text', 'label': '文字'},
  {'id': 'erase', 'label': '消除'},
];

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  String _activeTool = 'beauty';
  bool _saving = false;

  IconData _iconFor(String id) {
    switch (id) {
      case 'beauty':
        return Icons.face;
      case 'idphoto':
        return Icons.portrait;
      case 'filter':
        return Icons.auto_awesome;
      case 'adjust':
        return Icons.tune;
      case 'crop':
        return Icons.crop;
      case 'sticker':
        return Icons.emoji_emotions;
      case 'text':
        return Icons.text_fields;
      case 'erase':
        return Icons.auto_fix_high;
      default:
        return Icons.image;
    }
  }

  Widget _panelFor(String id) {
    switch (id) {
      case 'beauty':
        return const BeautyPanel();
      case 'idphoto':
        return const IdPhotoPanel();
      case 'filter':
        return const FilterPanel();
      case 'adjust':
        return const AdjustPanel();
      case 'crop':
        return const CropPanel();
      case 'sticker':
        return const StickerPanel();
      case 'text':
        return const TextPanel();
      case 'erase':
        return const ErasePanel();
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final state = context.read<EditorState>();
    final bytes = await state.export();
    setState(() => _saving = false);
    if (bytes == null) {
      _toast('导出失败');
      return;
    }
    try {
      final hasAccess = await Gal.hasPermission(toAlbum: true);
      if (!hasAccess) {
        final granted = await Gal.requestPermission(toAlbum: true);
        if (!granted) {
          _toast('需要相册权限才能保存');
          return;
        }
      }
      final name = 'xiutu_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await Gal.putImageBytes(bytes, name: name);
      _toast('已保存到相册');
    } catch (e) {
      _toast('保存失败: $e');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EditorState>(
      builder: (context, state, _) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text('编辑照片', style: TextStyle(fontSize: 16)),
            actions: [
              IconButton(
                icon: const Icon(Icons.undo),
                color: state.canUndo ? Colors.white : Colors.white30,
                onPressed: state.canUndo ? () => state.undo() : null,
              ),
              IconButton(
                icon: const Icon(Icons.redo),
                color: state.canRedo ? Colors.white : Colors.white30,
                onPressed: state.canRedo ? () => state.redo() : null,
              ),
              TextButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: const Text('保存'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(child: PhotoCanvas(activeTool: _activeTool)),
              const Divider(height: 1, color: Colors.white12),
              SizedBox(
                height: 72,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: kTools.length,
                  itemBuilder: (context, i) {
                    final t = kTools[i];
                    final selected = _activeTool == t['id'];
                    return GestureDetector(
                      onTap: () => setState(() => _activeTool = t['id']!),
                      child: Container(
                        width: 64,
                        color: Colors.transparent,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _iconFor(t['id']!),
                              color: selected
                                  ? const Color(0xFF7C5CFC)
                                  : Colors.white70,
                              size: 24,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t['label']!,
                              style: TextStyle(
                                fontSize: 12,
                                color: selected ? Colors.white : Colors.white60,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                height: 150,
                color: const Color(0xFF16161C),
                child: _panelFor(_activeTool),
              ),
            ],
          ),
        );
      },
    );
  }
}
