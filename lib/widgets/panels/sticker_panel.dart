import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/editor_state.dart';

const List<String> kStickers = [
  '😀', '😂', '🥰', '😎', '🤩', '😍', '🥳', '🤔',
  '❤️', '✨', '🔥', '🌟', '🌈', '☀️', '🌸', '🍀',
  '🎉', '🎁', '🎈', '👑', '💎', '⚡', '💫', '🦋',
];

class StickerPanel extends StatelessWidget {
  const StickerPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      scrollDirection: Axis.horizontal,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 56,
      ),
      itemCount: kStickers.length,
      itemBuilder: (context, i) {
        return GestureDetector(
          onTap: () => state.addLayer(OverlayLayer(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            text: kStickers[i],
            isText: false,
            x: 0,
            y: 0,
          )),
          child: Center(
            child: Text(kStickers[i], style: const TextStyle(fontSize: 34)),
          ),
        );
      },
    );
  }
}
