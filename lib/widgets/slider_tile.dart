import 'package:flutter/material.dart';

/// 通用滑块：名称 + 数值 + 复位。
class SliderTile extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const SliderTile({
    super.key,
    required this.label,
    required this.value,
    this.min = -100,
    this.max = 100,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 13))),
          Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              value.round().toString(),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.restart_alt, size: 18),
            onPressed: () => onChanged(0),
            tooltip: '复位',
          ),
        ],
      ),
    );
  }
}
