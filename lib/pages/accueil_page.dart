import 'package:flutter/material.dart';

import '../widgets/tuile_accueil.dart';
import 'documents_page.dart';
import 'identification_page.dart';
import 'smbp_page.dart';
import 'sorties_page.dart';

class AccueilPage extends StatelessWidget {
  const AccueilPage({super.key});

  void _ouvrirPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SMBP Nature'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.95,
          children: [
            TuileAccueil(
              titre: 'La SMBP',
              sousTitre: 'Bureau, CA et équipes',
              icone: Icons.groups,
              imageAsset: 'assets/images/smbp.png',
              couleur: const Color(0xFF4F5DA8),
              onTap: () {
                _ouvrirPage(context, const SmbpPage());
              },
            ),
            TuileAccueil(
              titre: 'Sorties',
              sousTitre: 'Calendrier 2026',
              icone: Icons.hiking,
              couleur: const Color(0xFFD97A22),
              onTap: () {
                _ouvrirPage(context, const SortiesPage());
              },
            ),
            TuileAccueil(
              titre: 'Documents',
              sousTitre: 'Bulletins et assemblées générales',
              icone: Icons.menu_book_rounded,
              couleur: const Color(0xFF8A2F5D),
              onTap: () {
                _ouvrirPage(context, const DocumentsPage());
              },
            ),
            TuileAccueil(
              titre: "Comment j'identifie…",
              sousTitre: 'Premiers pas pour débuter',
              icone: Icons.travel_explore,
              couleur: const Color(0xFF4F5DA8),
              onTap: () {
                _ouvrirPage(context, const IdentificationPage());
              },
            ),
          ],
        ),
      ),
    );
  }
}
