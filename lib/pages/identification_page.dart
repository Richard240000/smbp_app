import 'package:flutter/material.dart';

class IdentificationPage extends StatelessWidget {
  const IdentificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Comment j'identifie…"),
      ),
      body: const Center(
        child: Text(
          'Premiers critères d’observation\n'
          'pour les débutants',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}