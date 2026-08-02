import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/personne.dart';

class CartePersonne extends StatelessWidget {
  final Personne personne;
  final List<String> fonctions;

  const CartePersonne({
    super.key,
    required this.personne,
    this.fonctions = const [],
  });

  Future<void> _ouvrirTelephone(
    BuildContext context,
    String numero,
  ) async {
    final numeroNettoye = numero.replaceAll(
      RegExp(r'[^0-9+]'),
      '',
    );

    if (numeroNettoye.isEmpty) {
      return;
    }

    final uri = Uri(
      scheme: 'tel',
      path: numeroNettoye,
    );

    try {
      final ouvertureReussie = await launchUrl(uri);

      if (!ouvertureReussie && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible d’ouvrir l’application Téléphone.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible d’ouvrir l’application Téléphone.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _ouvrirEmail(
    BuildContext context,
    String email,
  ) async {
    final adresse = email.trim();

    if (adresse.isEmpty) {
      return;
    }

    final uri = Uri(
      scheme: 'mailto',
      path: adresse,
    );

    try {
      final ouvertureReussie = await launchUrl(uri);

      if (!ouvertureReussie && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible d’ouvrir l’application de messagerie.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible d’ouvrir l’application de messagerie.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const vertForet = Color(0xFF244D3B);
    const vertClair = Color(0xFFE8F0EB);
    const texteSecondaire = Color(0xFF66736A);

    final fonctionsAffichees = fonctions.isNotEmpty
        ? fonctions
        : [
            if (personne.fonction.trim().isNotEmpty)
              personne.fonction.trim(),
          ];

    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE6EBE7),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 9,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: const BoxDecoration(
                color: vertForet,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(17),
                  bottomLeft: Radius.circular(17),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 15, 14, 15),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AvatarPersonne(
                      nom: personne.nom,
                      photo: personne.photo,
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            personne.nom,
                            style: const TextStyle(
                              color: Color(0xFF253129),
                              fontSize: 16,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (fonctionsAffichees.isNotEmpty) ...[
                            const SizedBox(height: 9),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: fonctionsAffichees
                                  .map(
                                    (fonction) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: vertClair,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        fonction,
                                        style: const TextStyle(
                                          color: vertForet,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                          ],
                          if ((personne.discipline ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 11),
                            _LigneInformation(
                              icone: Icons.biotech_outlined,
                              texte: personne.discipline!.trim(),
                              couleur: texteSecondaire,
                            ),
                          ],
                          if ((personne.telephone ?? '')
                                  .trim()
                                  .isNotEmpty ||
                              (personne.email ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Divider(height: 1),
                          ],
                          if ((personne.telephone ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 11),
                            _LigneInformation(
                              icone: Icons.phone_outlined,
                              texte: personne.telephone!.trim(),
                              couleur: vertForet,
                              onTap: () => _ouvrirTelephone(
                                context,
                                personne.telephone!.trim(),
                              ),
                            ),
                          ],
                          if ((personne.email ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _LigneInformation(
                              icone: Icons.email_outlined,
                              texte: personne.email!.trim(),
                              couleur: vertForet,
                              onTap: () => _ouvrirEmail(
                                context,
                                personne.email!.trim(),
                              ),
                            ),
                          ],
                          if ((personne.presentation ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              personne.presentation!.trim(),
                              style: const TextStyle(
                                color: texteSecondaire,
                                fontSize: 13.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarPersonne extends StatelessWidget {
  final String nom;
  final String? photo;

  const _AvatarPersonne({
    required this.nom,
    required this.photo,
  });

  String get initiales {
    final parties = nom
        .trim()
        .split(RegExp(r'\s+'))
        .where((element) => element.isNotEmpty)
        .toList();

    if (parties.isEmpty) {
      return '?';
    }

    if (parties.length == 1) {
      return parties.first.substring(0, 1).toUpperCase();
    }

    return '${parties.first.substring(0, 1)}${parties.last.substring(0, 1)}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    const vertForet = Color(0xFF244D3B);
    const vertClair = Color(0xFFE8F0EB);

    final urlPhoto = (photo ?? '').trim();

    return CircleAvatar(
      radius: 26,
      backgroundColor: vertClair,
      backgroundImage:
          urlPhoto.isNotEmpty ? CachedNetworkImageProvider(urlPhoto) : null,
      child: urlPhoto.isEmpty
          ? Text(
              initiales,
              style: const TextStyle(
                color: vertForet,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            )
          : null,
    );
  }
}

class _LigneInformation extends StatelessWidget {
  final IconData icone;
  final String texte;
  final Color couleur;
  final VoidCallback? onTap;

  const _LigneInformation({
    required this.icone,
    required this.texte,
    required this.couleur,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final contenu = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icone,
          size: 17,
          color: couleur,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            texte,
            style: TextStyle(
              color: couleur,
              fontSize: 13,
              height: 1.35,
              fontWeight:
                  onTap != null ? FontWeight.w700 : FontWeight.normal,
              decoration:
                  onTap != null ? TextDecoration.underline : null,
              decorationColor: couleur,
            ),
          ),
        ),
      ],
    );

    if (onTap == null) {
      return contenu;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 2,
            vertical: 4,
          ),
          child: contenu,
        ),
      ),
    );
  }
}
