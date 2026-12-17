import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/editor_screen.dart';

class PhotoEditorApp extends StatelessWidget {
  const PhotoEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '困图',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C5CFC),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0E0E12),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0E0E12),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: const Color(0xFF7C5CFC),
          thumbColor: Colors.white,
          inactiveTrackColor: Colors.white24,
          overlayColor: const Color(0x337C5CFC),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomeScreen(),
        '/editor': (_) => const EditorScreen(),
      },
    );
  }
}
