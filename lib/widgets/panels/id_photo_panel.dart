import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/id_photo.dart';
import '../../models/editor_state.dart';

/// 证件照面板：换底色 + 规格裁剪 + 6 寸排版导出。
class IdPhotoPanel extends StatelessWidget {
  const IdPhotoPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 44,
                child: Text('底色', style: TextStyle(fontSize: 13)),
              ),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: kIdBackgrounds.length + 1,
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        final sel = state.idBgId == null;
                        return _chip(
                          label: '原底',
                          selected: sel,
                          child: const Icon(Icons.block, size: 18, color: Colors.white54),
                          onTap: () => state.setIdBackground(null),
                        );
                      }
                      final bg = kIdBackgrounds[i - 1];
                      final sel = state.idBgId == bg.id;
                      return _chip(
                        label: bg.name,
                        selected: sel,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(bg.top),
                                Color(bg.bottom),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            border: Border.all(color: Colors.white30),
                          ),
                        ),
                        onTap: () => state.setIdBackground(bg.id),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(
                width: 44,
                child: Text('尺寸', style: TextStyle(fontSize: 13)),
              ),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: kIdPhotoSpecs.length + 1,
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return _textChip('不裁', state.idSpecId == null,
                            () => state.setIdSpec(null));
                      }
                      final s = kIdPhotoSpecs[i - 1];
                      return _textChip(
                          s.name, state.idSpecId == s.id, () => state.setIdSpec(s.id));
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const SizedBox(
                width: 44,
                child: Text('排版', style: TextStyle(fontSize: 13)),
              ),
              Switch(
                value: state.idLayout,
                onChanged: state.idSpecId == null
                    ? null
                    : (v) => state.setIdLayout(v),
                activeThumbColor: const Color(0xFF7C5CFC),
              ),
              Expanded(
                child: Text(
                  state.idSpecId == null
                      ? '先选证件照尺寸，再开启 6 寸相纸排版'
                      : '导出 6 寸相纸：自动排满 + 裁切线',
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required Widget child,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF2F2A55) : const Color(0xFF23232B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: selected ? const Color(0xFF7C5CFC) : Colors.white12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _textChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF2F2A55) : const Color(0xFF23232B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: selected ? const Color(0xFF7C5CFC) : Colors.white12),
        ),
        child: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
