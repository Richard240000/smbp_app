import 'package:flutter/material.dart';

import '../models/sortie.dart';
import '../services/api_service.dart';
import '../widgets/carte_sortie.dart';

class SortiesPage extends StatefulWidget {
  const SortiesPage({super.key});

  @override
  State<SortiesPage> createState() => _SortiesPageState();
}

class _SortiesPageState extends State<SortiesPage> {
  late Future<List<Sortie>> _futureSorties;

  final TextEditingController _rechercheController = TextEditingController();

  List<Sortie> _toutesLesSorties = const [];
  String _recherche = '';

  @override
  void initState() {
    super.initState();
    _chargerSorties();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  void _chargerSorties() {
    _futureSorties = ApiService.chargerSorties(annee: 2026);
  }

  Future<void> _actualiser() async {
    setState(_chargerSorties);
    await _futureSorties;
  }

  void _mettreAJourRecherche(String valeur) {
    setState(() {
      _recherche = valeur;
    });
  }

  void _effacerRecherche() {
    _rechercheController.clear();

    setState(() {
      _recherche = '';
    });

    FocusScope.of(context).unfocus();
  }

 List<Sortie> _filtrerSorties(List<Sortie> sorties) {

  final rechercheNormalisee = _normaliser(_recherche);

  if (rechercheNormalisee.isEmpty) {
    return sorties;
  }

  final mots = rechercheNormalisee
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .toList();

  bool correspond(String texte) =>
      mots.every(texte.contains);

  final principaux = sorties.where((sortie) {

    final principal = _normaliser([
      sortie.intituleSource,
      sortie.categorie,
      sortie.ville,
      sortie.lieuRendezVous,
      sortie.responsables,
      sortie.responsableIdentification,
      sortie.pedagogique ? 'pédagogique' : '',
      _nomMois(sortie.dateDebut.month),
      sortie.dateDebut.year.toString(),
    ].whereType<String>().join(' '));

    return correspond(principal);

  }).toList();

  if (principaux.isNotEmpty) {
    return principaux;
  }

  return sorties.where((sortie) {

    final complet = _normaliser([
      sortie.intituleSource,
      sortie.categorie,
      sortie.ville,
      sortie.lieuRendezVous,
      sortie.responsables,
      sortie.responsableIdentification,
      sortie.inscription,
      sortie.piqueNique,
      sortie.commentaire,
      sortie.pedagogique ? 'pédagogique' : '',
      _nomMois(sortie.dateDebut.month),
      sortie.dateDebut.year.toString(),
    ].whereType<String>().join(' '));

    return correspond(complet);

  }).toList();
}

  String _normaliser(String texte) {
    return texte
        .toLowerCase()
        .replaceAll(RegExp(r'[àâäáãå]'), 'a')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îïíì]'), 'i')
        .replaceAll(RegExp(r'[ôöóòõ]'), 'o')
        .replaceAll(RegExp(r'[ùûüú]'), 'u')
        .replaceAll(RegExp(r'[ÿý]'), 'y')
        .replaceAll(RegExp(r'[œ]'), 'oe')
        .replaceAll(RegExp(r'[æ]'), 'ae')
        .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _nomMois(int mois) {
    const moisFrancais = [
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

    return moisFrancais[mois - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sorties 2026'),
      ),
      body: FutureBuilder<List<Sortie>>(
        future: _futureSorties,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return _VueErreur(
              message: snapshot.error.toString(),
              onReessayer: () {
                setState(_chargerSorties);
              },
            );
          }

          _toutesLesSorties = snapshot.data ?? const <Sortie>[];
          final sortiesAffichees = _filtrerSorties(_toutesLesSorties);

          if (_toutesLesSorties.isEmpty) {
            return RefreshIndicator(
              onRefresh: _actualiser,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),
                  Icon(Icons.event_busy_outlined, size: 64),
                  SizedBox(height: 16),
                  Center(
                    child: Text('Aucune sortie disponible.'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _actualiser,
            child: CustomScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _EnteteSorties(
                    nombreSorties: _toutesLesSorties.length,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _ZoneRecherche(
                    controller: _rechercheController,
                    recherche: _recherche,
                    nombreResultats: sortiesAffichees.length,
                    onChanged: _mettreAJourRecherche,
                    onEffacer: _effacerRecherche,
                  ),
                ),
                if (sortiesAffichees.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _AucunResultat(
                      recherche: _recherche,
                      onEffacer: _effacerRecherche,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          return CarteSortie(
                            sortie: sortiesAffichees[index],
                          );
                        },
                        childCount: sortiesAffichees.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ZoneRecherche extends StatelessWidget {
  final TextEditingController controller;
  final String recherche;
  final int nombreResultats;
  final ValueChanged<String> onChanged;
  final VoidCallback onEffacer;

  const _ZoneRecherche({
    required this.controller,
    required this.recherche,
    required this.nombreResultats,
    required this.onChanged,
    required this.onEffacer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Ville, mois, activité, responsable…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: recherche.trim().isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer la recherche',
                      onPressed: onEffacer,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Theme.of(context)
                      .colorScheme
                      .outlineVariant,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                ),
              ),
            ),
          ),
          if (recherche.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '$nombreResultats résultat${nombreResultats > 1 ? 's' : ''}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AucunResultat extends StatelessWidget {
  final String recherche;
  final VoidCallback onEffacer;

  const _AucunResultat({
    required this.recherche,
    required this.onEffacer,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              'Aucune activité trouvée pour « $recherche ».',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onEffacer,
              icon: const Icon(Icons.close_rounded),
              label: const Text('Effacer la recherche'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnteteSorties extends StatelessWidget {
  final int nombreSorties;

  const _EnteteSorties({
    required this.nombreSorties,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withValues(alpha: 0.78),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            blurRadius: 10,
            offset: Offset(0, 4),
            color: Colors.black12,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Programme des activités',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$nombreSorties manifestations proposées en 2026',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VueErreur extends StatelessWidget {
  final String message;
  final VoidCallback onReessayer;

  const _VueErreur({
    required this.message,
    required this.onReessayer,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              'Impossible de charger les sorties.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onReessayer,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
