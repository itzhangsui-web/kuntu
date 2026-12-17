import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/editor_state.dart';

class CropPanel extends StatelessWidget {
  const CropPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _btn(Icons.rotate_90_degrees_ccw, '旋转', () => state.rotate()),
          _btn(Icons.crop, '裁剪', () => _showCropOptions(context, state)),
          _btn(Icons.flip, '重置', () {
            state.commitCrop();
            state.setCrop(1);
          }),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, String label, VoidCallback onTap) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: const Color(0xFF2A2A33),
          child: IconButton(icon: Icon(icon), color: Colors.white, onPressed: onTap),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  void _showCropOptions(BuildContext context, EditorState state) {
    void pick(double factor) {
      state.commitCrop();
      state.setCrop(factor);
      Navigator.pop(context);
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C22),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('裁剪比例', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ratio('原图', 1.0, () => pick(1.0)),
                  _ratio('3:4', 0.8, () => pick(0.8)),
                  _ratio('1:2', 0.6, () => pick(0.6)),
                  _ratio('9:16', 0.55, () => pick(0.55)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ratio(String label, double factor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A33),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white24),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
