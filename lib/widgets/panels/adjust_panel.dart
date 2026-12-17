import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/editor_state.dart';
import '../slider_tile.dart';

class AdjustPanel extends StatelessWidget {
  const AdjustPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final a = state.adjust;
    return SingleChildScrollView(
      child: Column(
        children: [
          SliderTile(label: '亮度', value: a.brightness,
              onChanged: (v) => state.setAdjust(a.copyWith(brightness: v))),
          SliderTile(label: '对比度', value: a.contrast,
              onChanged: (v) => state.setAdjust(a.copyWith(contrast: v))),
          SliderTile(label: '饱和度', value: a.saturation,
              onChanged: (v) => state.setAdjust(a.copyWith(saturation: v))),
          SliderTile(label: '色温', value: a.warmth,
              onChanged: (v) => state.setAdjust(a.copyWith(warmth: v))),
          SliderTile(label: '曝光', value: a.exposure,
              onChanged: (v) => state.setAdjust(a.copyWith(exposure: v))),
          SliderTile(label: '高光', value: a.highlights,
              onChanged: (v) => state.setAdjust(a.copyWith(highlights: v))),
          SliderTile(label: '阴影', value: a.shadows,
              onChanged: (v) => state.setAdjust(a.copyWith(shadows: v))),
          SliderTile(label: '锐化', value: a.sharpness, min: 0, max: 100,
              onChanged: (v) => state.setAdjust(a.copyWith(sharpness: v))),
        ],
      ),
    );
  }
}
