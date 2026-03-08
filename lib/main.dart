import 'package:flutter/material.dart';
import 'theme.dart';
import 'pages/main_layout.dart';

void main() {
  runApp(const InspectraApp());
}

class InspectraApp extends StatelessWidget {
  const InspectraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inspectra Ai',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainLayout(),
    );
  }
}
