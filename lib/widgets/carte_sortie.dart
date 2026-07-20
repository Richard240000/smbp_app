import 'package:flutter/material.dart';

import '../models/sortie.dart';

class CarteSortie extends StatelessWidget {
  final Sortie sortie;

  const CarteSortie({
    super.key,
    required this.sortie,
  });

  @override
  Widget build(BuildContext context) {
    final styleCategorie = _styleCategorie(sortie.categorie);
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: styleCategorie.couleur.withValues(alpha: 0.12),
              border: Border(
                left: BorderSide(
                  color: styleCategorie.couleur,
                  width: 6,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: styleCategorie.couleur,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    styleCategorie.icone,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    sortie.categorie,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: styleCategorie.couleur,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (sortie.pedagogique)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: styleCategorie.couleur,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Pédagogique',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sortie.intituleSource,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _LigneInformation(
                        icone: Icons.calendar_month_rounded,
                        texte: _formaterPeriode(sortie),
                        couleur: styleCategorie.couleur,
                        texteEnGras: true,
                      ),
                      if (sortie.heureDebut != null)
                        _LigneInformation(
                          icone: Icons.schedule_rounded,
                          texte: _formaterHeure(sortie.heureDebut!),
                          couleur: styleCategorie.couleur,
                        ),
                    ],
                  ),
                ),
                if (sortie.ville != null ||
                    sortie.lieuRendezVous != null) ...[
                  const SizedBox(height: 14),
                  _TitreSection(
                    icone: Icons.place_rounded,
                    titre: 'Lieu de rendez-vous',
                    couleur: styleCategorie.couleur,
                  ),
                  if (sortie.ville != null)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 30,
                        top: 4,
                      ),
                      child: Text(
                        sortie.ville!.toUpperCase(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  if (sortie.lieuRendezVous != null)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 30,
                        top: 3,
                      ),
                      child: Text(sortie.lieuRendezVous!),
                    ),
                ],
                if (sortie.responsables != null) ...[
                  const SizedBox(height: 14),
                  _TitreSection(
                    icone: Icons.person_rounded,
                    titre: 'Responsable${_estPluriel(sortie.responsables!) ? 's' : ''}',
                    couleur: styleCategorie.couleur,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 30,
                      top: 4,
                    ),
                    child: Text(sortie.responsables!),
                  ),
                ],
                if (_aDesInformationsComplementaires(sortie)) ...[
                  const Divider(height: 28),
                  if (sortie.responsableIdentification != null)
                    _BlocDetail(
                      titre: 'Responsable de l’identification',
                      texte: sortie.responsableIdentification!,
                      icone: Icons.search_rounded,
                      couleur: styleCategorie.couleur,
                    ),
                  if (sortie.inscription != null)
                    _BlocDetail(
                      titre: 'Inscription',
                      texte: sortie.inscription!,
                      icone: Icons.edit_calendar_rounded,
                      couleur: styleCategorie.couleur,
                    ),
                  if (sortie.piqueNique != null)
                    _BlocDetail(
                      titre: 'Pique-nique',
                      texte: sortie.piqueNique!,
                      icone: Icons.lunch_dining_rounded,
                      couleur: styleCategorie.couleur,
                    ),
                  if (sortie.commentaire != null)
                    _BlocDetail(
                      titre: 'Informations complémentaires',
                      texte: sortie.commentaire!,
                      icone: Icons.info_outline_rounded,
                      couleur: styleCategorie.couleur,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _aDesInformationsComplementaires(Sortie sortie) {
    return sortie.responsableIdentification != null ||
        sortie.inscription != null ||
        sortie.piqueNique != null ||
        sortie.commentaire != null;
  }

  bool _estPluriel(String texte) {
    return texte.contains(',') ||
        texte.contains(' et ') ||
        texte.contains(';') ||
        texte.contains('/');
  }

  _StyleCategorie _styleCategorie(String categorie) {
    final valeur = categorie.toLowerCase();

    if (valeur.contains('botan')) {
      return const _StyleCategorie(
        icone: Icons.local_florist_rounded,
        couleur: Color(0xFF2E7D32),
      );
    }

    if (valeur.contains('mycolog')) {
      return const _StyleCategorie(
        icone: Icons.park_rounded,
        couleur: Color(0xFF8D4E2A),
      );
    }

    if (valeur.contains('exposition')) {
      return const _StyleCategorie(
        icone: Icons.museum_rounded,
        couleur: Color(0xFF6A1B9A),
      );
    }

    if (valeur.contains('stand')) {
      return const _StyleCategorie(
        icone: Icons.storefront_rounded,
        couleur: Color(0xFF1565C0),
      );
    }

    return const _StyleCategorie(
      icone: Icons.hiking_rounded,
      couleur: Color(0xFFD26A18),
    );
  }

  String _formaterPeriode(Sortie sortie) {
    final debut = _formaterDate(sortie.dateDebut);

    if (sortie.dateFin == null ||
        _memeJour(sortie.dateDebut, sortie.dateFin!)) {
      return debut;
    }

    return 'Du $debut au ${_formaterDate(sortie.dateFin!)}';
  }

  bool _memeJour(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formaterDate(DateTime date) {
    const jours = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];

    const mois = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];

    return '${jours[date.weekday - 1]} ${date.day} '
        '${mois[date.month - 1]} ${date.year}';
  }

  String _formaterHeure(String heure) {
    final parties = heure.split(':');

    if (parties.length < 2) {
      return heure;
    }

    final minutes = parties[1];

    if (minutes == '00') {
      return '${parties[0]} h';
    }

    return '${parties[0]} h $minutes';
  }
}

class _StyleCategorie {
  final IconData icone;
  final Color couleur;

  const _StyleCategorie({
    required this.icone,
    required this.couleur,
  });
}

class _LigneInformation extends StatelessWidget {
  final IconData icone;
  final String texte;
  final Color couleur;
  final bool texteEnGras;

  const _LigneInformation({
    required this.icone,
    required this.texte,
    required this.couleur,
    this.texteEnGras = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icone,
            size: 21,
            color: couleur,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              texte,
              style: TextStyle(
                fontWeight:
                    texteEnGras ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TitreSection extends StatelessWidget {
  final IconData icone;
  final String titre;
  final Color couleur;

  const _TitreSection({
    required this.icone,
    required this.titre,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icone,
          size: 21,
          color: couleur,
        ),
        const SizedBox(width: 9),
        Text(
          titre,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}

class _BlocDetail extends StatelessWidget {
  final String titre;
  final String texte;
  final IconData icone;
  final Color couleur;

  const _BlocDetail({
    required this.titre,
    required this.texte,
    required this.icone,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icone,
            size: 21,
            color: couleur,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 3),
                Text(texte),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
