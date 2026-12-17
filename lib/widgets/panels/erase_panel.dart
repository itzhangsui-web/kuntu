import 'package:flutter/material.dart';

class ErasePanel extends StatelessWidget {
  const ErasePanel({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Center(
        child: Text(
          '在照片上点击或拖动要消除的位置',
          style: TextStyle(color: Colors.white70, fontSize: 14),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
