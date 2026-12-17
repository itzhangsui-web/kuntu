import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/editor_state.dart';
import '../slider_tile.dart';

class BeautyPanel extends StatelessWidget {
  const BeautyPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final b = state.beauty;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          if (state.face == null)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('未检测到人脸，瘦脸/大眼不可用；磨皮美白仍有效',
                  style: TextStyle(color: Colors.orange, fontSize: 12)),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => state.applyOneTapBeauty(),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('一键美颜'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C5CFC),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          SliderTile(
            label: '磨皮', value: b.smooth, min: 0, max: 100,
            onChanged: (v) => state.setBeauty(b.copyWith(smooth: v)),
          ),
          SliderTile(
            label: '美白', value: b.whiten, min: 0, max: 100,
            onChanged: (v) => state.setBeauty(b.copyWith(whiten: v)),
          ),
          SliderTile(
            label: '红润', value: b.ruddy, min: 0, max: 100,
            onChanged: (v) => state.setBeauty(b.copyWith(ruddy: v)),
          ),
          SliderTile(
            label: '瘦脸', value: b.thinFace, min: 0, max: 100,
            onChanged: (v) => state.setBeauty(b.copyWith(thinFace: v)),
          ),
          SliderTile(
            label: '大眼', value: b.eyeEnlarge, min: 0, max: 100,
            onChanged: (v) => state.setBeauty(b.copyWith(eyeEnlarge: v)),
          ),
          SliderTile(
            label: '瘦鼻', value: b.noseSlim, min: 0, max: 100,
            onChanged: (v) => state.setBeauty(b.copyWith(noseSlim: v)),
          ),
          SliderTile(
            label: '长腿增高', value: state.stretch, min: 0, max: 100,
            onChanged: (v) => state.setStretch(v),
          ),
        ],
      ),
    );
  }
}
