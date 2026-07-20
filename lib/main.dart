import 'package:flutter/material.dart';

import 'pages/accueil_page.dart';

void main() {
  runApp(const SmbpApp());
}

class SmbpApp extends StatelessWidget {
  const SmbpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SMBP Nature',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F5DA8)),

        scaffoldBackgroundColor: const Color(0xFFF5F6FA),

        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF4F5DA8),
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 2,
        ),
      ),
      home: const AccueilPage(),
    );
  }
}
