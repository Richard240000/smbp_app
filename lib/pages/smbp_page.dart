import 'package:flutter/material.dart';

class SmbpPage extends StatelessWidget {
  const SmbpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('La SMBP'),
      ),
      body: const Center(
        child: Text(
          'Bureau, conseil d’administration\n'
          'et équipe scientifique et technique',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}