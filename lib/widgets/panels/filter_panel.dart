import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/filter_presets.dart';
import '../../models/editor_state.dart';

class FilterPanel extends StatelessWidget {
  const FilterPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: kFilters.length,
        itemBuilder: (context, i) {
          final f = kFilters[i];
          final selected = state.filterId == f.id;
          return GestureDetector(
            onTap: () => state.setFilter(f.id),
            child: Container(
              width: 78,
              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Column(
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: selected
                          ? Border.all(color: const Color(0xFF7C5CFC), width: 3)
                          : null,
                      gradient: _gradientFor(f),
                    ),
                    child: Center(
                      child: Text(
                        f.id == 'none' ? '原图' : f.name.substring(0, 1),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(f.name,
                      style: TextStyle(
                          fontSize: 12,
                          color: selected ? Colors.white : Colors.white60)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  LinearGradient _gradientFor(FilterPreset f) {
    Color tint;
    if (f.id == 'mono') tint = Colors.grey;
    else if (f.warmth > 0.15) tint = Colors.orange;
    else if (f.warmth < -0.15) tint = Colors.blue;
    else if (f.fade > 0.1) tint = Colors.brown;
    else if (f.saturation > 0.2) tint = Colors.pink;
    else tint = const Color(0xFF7C5CFC);
    return LinearGradient(
      colors: [tint.withOpacity(0.7), tint.withOpacity(0.25)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }
}
