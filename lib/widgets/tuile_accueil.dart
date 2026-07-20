import 'package:flutter/material.dart';

class TuileAccueil extends StatelessWidget {
  const TuileAccueil({
    super.key,
    required this.titre,
    required this.sousTitre,
    required this.icone,
    required this.couleur,
    this.imageAsset,
    required this.onTap,
  });

  final String titre;
  final String sousTitre;
  final IconData icone;
  final Color couleur;
  final String? imageAsset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: couleur,
      elevation: 5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (imageAsset != null)
                Image.asset(
                  imageAsset!,
                  height: 58,
                  fit: BoxFit.contain,
                )
              else
                Icon(
                  icone,
                  size: 40,
                  color: Colors.white,
                ),
              const SizedBox(height: 8),
              Text(
                titre,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sousTitre,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}