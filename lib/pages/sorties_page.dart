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
  String? _categorieSelectionnee;
  String? _villeSelectionnee;

  @override
  void initState() {
    super.initState();
    _chargerSorties();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _actualiserDepuisServeurSilencieusement();
    });
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  void _chargerSorties() {
    _futureSorties = ApiService.chargerSorties(
      annee: 2026,
    );
  }

  Future<void> _actualiser() async {
    final sorties = await ApiService.chargerSorties(
      annee: 2026,
      forcerReseau: true,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _futureSorties = Future.value(sorties);
    });
  }

  Future<void> _actualiserDepuisServeurSilencieusement() async {
    try {
      final sorties = await ApiService.chargerSorties(
        annee: 2026,
        forcerReseau: true,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _futureSorties = Future.value(sorties);
      });
    } catch (_) {
      // Le cache déjà affiché reste utilisable hors connexion.
    }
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

  void _reinitialiserFiltres() {
    _rechercheController.clear();

    setState(() {
      _recherche = '';
      _categorieSelectionnee = null;
      _villeSelectionnee = null;
    });

    FocusScope.of(context).unfocus();
  }

  List<String> _categoriesDisponibles(List<Sortie> sorties) {
    final categories = sorties
        .map((sortie) => sortie.categorie?.trim() ?? '')
        .where((categorie) => categorie.isNotEmpty)
        .toSet()
        .toList();

    categories.sort(
      (a, b) => _normaliser(a).compareTo(_normaliser(b)),
    );

    return categories;
  }

  List<String> _villesDisponibles(List<Sortie> sorties) {
    final villes = sorties
        .map((sortie) => sortie.ville?.trim() ?? '')
        .where((ville) => ville.isNotEmpty)
        .toSet()
        .toList();

    villes.sort(
      (a, b) => _normaliser(a).compareTo(_normaliser(b)),
    );

    return villes;
  }

  List<Sortie> _filtrerSorties(List<Sortie> sorties) {
    final sortiesFiltres = sorties.where((sortie) {
      final categorieCorrespond = _categorieSelectionnee == null ||
          sortie.categorie?.trim() == _categorieSelectionnee;

      final villeCorrespond =
          _villeSelectionnee == null || sortie.ville?.trim() == _villeSelectionnee;

      return categorieCorrespond && villeCorrespond;
    }).toList();

    final rechercheNormalisee = _normaliser(_recherche);

    if (rechercheNormalisee.isEmpty) {
      return sortiesFiltres;
    }

    final mots = rechercheNormalisee
        .split(RegExp(r'\s+'))
        .where((mot) => mot.isNotEmpty)
        .toList();

    bool correspond(String texte) {
      return mots.every(texte.contains);
    }

    final resultatsPrincipaux = sortiesFiltres.where((sortie) {
      final contenuPrincipal = _normaliser(
        [
          sortie.intituleSource,
          sortie.categorie,
          sortie.ville,
          sortie.lieuRendezVous,
          sortie.responsables,
          sortie.responsableIdentification,
          sortie.pedagogique ? 'pédagogique' : '',
          _nomMois(sortie.dateDebut.month),
          sortie.dateDebut.year.toString(),
        ].whereType<String>().join(' '),
      );

      return correspond(contenuPrincipal);
    }).toList();

    if (resultatsPrincipaux.isNotEmpty) {
      return resultatsPrincipaux;
    }

    return sortiesFiltres.where((sortie) {
      final contenuComplet = _normaliser(
        [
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
        ].whereType<String>().join(' '),
      );

      return correspond(contenuComplet);
    }).toList();
  }

  bool get _filtresActifs {
    return _recherche.trim().isNotEmpty ||
        _categorieSelectionnee != null ||
        _villeSelectionnee != null;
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

          final categories = _categoriesDisponibles(_toutesLesSorties);
          final villes = _villesDisponibles(_toutesLesSorties);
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
                  child: _ZoneRechercheEtFiltres(
                    controller: _rechercheController,
                    recherche: _recherche,
                    categories: categories,
                    villes: villes,
                    categorieSelectionnee: _categorieSelectionnee,
                    villeSelectionnee: _villeSelectionnee,
                    nombreResultats: sortiesAffichees.length,
                    filtresActifs: _filtresActifs,
                    onRechercheChanged: _mettreAJourRecherche,
                    onEffacerRecherche: _effacerRecherche,
                    onCategorieChanged: (valeur) {
                      setState(() {
                        _categorieSelectionnee = valeur;
                      });
                    },
                    onVilleChanged: (valeur) {
                      setState(() {
                        _villeSelectionnee = valeur;
                      });
                    },
                    onReinitialiser: _reinitialiserFiltres,
                  ),
                ),
                if (sortiesAffichees.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _AucunResultat(
                      onReinitialiser: _reinitialiserFiltres,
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

class _ZoneRechercheEtFiltres extends StatelessWidget {
  final TextEditingController controller;
  final String recherche;
  final List<String> categories;
  final List<String> villes;
  final String? categorieSelectionnee;
  final String? villeSelectionnee;
  final int nombreResultats;
  final bool filtresActifs;
  final ValueChanged<String> onRechercheChanged;
  final VoidCallback onEffacerRecherche;
  final ValueChanged<String?> onCategorieChanged;
  final ValueChanged<String?> onVilleChanged;
  final VoidCallback onReinitialiser;

  const _ZoneRechercheEtFiltres({
    required this.controller,
    required this.recherche,
    required this.categories,
    required this.villes,
    required this.categorieSelectionnee,
    required this.villeSelectionnee,
    required this.nombreResultats,
    required this.filtresActifs,
    required this.onRechercheChanged,
    required this.onEffacerRecherche,
    required this.onCategorieChanged,
    required this.onVilleChanged,
    required this.onReinitialiser,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            onChanged: onRechercheChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Ville, mois, activité, responsable…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: recherche.trim().isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer la recherche',
                      onPressed: onEffacerRecherche,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: theme.colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: theme.colorScheme.primary,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final champsCoteACote = constraints.maxWidth >= 560;

              final filtreCategorie = _FiltreDeroulant(
                label: 'Catégorie',
                icon: Icons.category_outlined,
                valeur: categorieSelectionnee,
                toutesLabel: 'Toutes les catégories',
                options: categories,
                onChanged: onCategorieChanged,
              );

              final filtreVille = _FiltreDeroulant(
                label: 'Ville',
                icon: Icons.location_city_outlined,
                valeur: villeSelectionnee,
                toutesLabel: 'Toutes les villes',
                options: villes,
                onChanged: onVilleChanged,
              );

              if (champsCoteACote) {
                return Row(
                  children: [
                    Expanded(child: filtreCategorie),
                    const SizedBox(width: 12),
                    Expanded(child: filtreVille),
                  ],
                );
              }

              return Column(
                children: [
                  filtreCategorie,
                  const SizedBox(height: 12),
                  filtreVille,
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$nombreResultats activité${nombreResultats > 1 ? 's' : ''} trouvée${nombreResultats > 1 ? 's' : ''}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (filtresActifs)
                TextButton.icon(
                  onPressed: onReinitialiser,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Réinitialiser'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FiltreDeroulant extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? valeur;
  final String toutesLabel;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _FiltreDeroulant({
    required this.label,
    required this.icon,
    required this.valeur,
    required this.toutesLabel,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: valeur,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      items: [
        DropdownMenuItem<String>(
          value: null,
          child: Text(toutesLabel),
        ),
        ...options.map(
          (option) => DropdownMenuItem<String>(
            value: option,
            child: Text(
              option,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }
}

class _AucunResultat extends StatelessWidget {
  final VoidCallback onReinitialiser;

  const _AucunResultat({
    required this.onReinitialiser,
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
              'Aucune activité ne correspond aux critères sélectionnés.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onReinitialiser,
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Réinitialiser les filtres'),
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
