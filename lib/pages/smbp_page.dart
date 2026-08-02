import 'package:flutter/material.dart';

import '../models/personne.dart';
import '../services/api_service.dart';
import '../widgets/carte_personne.dart';

class SmbpPage extends StatefulWidget {
  const SmbpPage({super.key});

  @override
  State<SmbpPage> createState() => _SmbpPageState();
}

class _SmbpPageState extends State<SmbpPage> {
  late Future<List<Personne>> _futurePersonnes;

  @override
  void initState() {
    super.initState();
    _chargerPersonnes();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _actualiserDepuisServeurSilencieusement();
    });
  }

  void _chargerPersonnes() {
    _futurePersonnes = ApiService.chargerPersonnes();
  }

  Future<void> _actualiser() async {
    final personnes = await ApiService.chargerPersonnes(
      forcerReseau: true,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _futurePersonnes = Future.value(personnes);
    });
  }

  Future<void> _actualiserDepuisServeurSilencieusement() async {
    try {
      final personnes = await ApiService.chargerPersonnes(
        forcerReseau: true,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _futurePersonnes = Future.value(personnes);
      });
    } catch (_) {
      // Le cache déjà affiché reste utilisable hors connexion.
    }
  }

  String _normaliserCategorie(String categorie) {
    final valeur = categorie.trim();

    if (valeur.isEmpty) {
      return 'Autres membres';
    }

    final valeurMinuscule = valeur.toLowerCase();

    if (valeurMinuscule == 'equipe scientifique' ||
        valeurMinuscule == 'équipe scientifique' ||
        valeurMinuscule == 'equipe scientifique et technique') {
      return 'Équipe scientifique et technique';
    }

    return valeur;
  }

  Map<String, List<GroupePersonne>> _regrouperParCategorie(
    List<Personne> personnes,
  ) {
    final categories = <String, List<Personne>>{};

    for (final personne in personnes) {
      final categorie = _normaliserCategorie(personne.categorie);
      categories.putIfAbsent(categorie, () => <Personne>[]).add(personne);
    }

    final resultat = <String, List<GroupePersonne>>{};

    for (final entree in categories.entries) {
      final categorie = entree.key;
      final lignes = entree.value;

      if (categorie == 'Équipe scientifique et technique') {
        resultat[categorie] = _regrouperPersonnesParNom(lignes);
      } else {
        final groupes = lignes
            .map(
              (personne) => GroupePersonne(
                personne: personne,
                fonctions: [
                  if (personne.fonction.trim().isNotEmpty)
                    personne.fonction.trim(),
                ],
              ),
            )
            .toList();

        groupes.sort(
          (a, b) => a.personne.ordreAffichage.compareTo(
            b.personne.ordreAffichage,
          ),
        );

        resultat[categorie] = groupes;
      }
    }

    final categoriesPrioritaires = <String>[
      'Bureau',
      "Conseil d'administration",
      'Conseil d’administration',
      'Équipe scientifique et technique',
    ];

    final entrees = resultat.entries.toList();

    int priorite(String categorie) {
      final index = categoriesPrioritaires.indexOf(categorie);
      return index == -1 ? categoriesPrioritaires.length : index;
    }

    entrees.sort((a, b) {
      final comparaisonPriorite =
          priorite(a.key).compareTo(priorite(b.key));

      if (comparaisonPriorite != 0) {
        return comparaisonPriorite;
      }

      return a.key.toLowerCase().compareTo(b.key.toLowerCase());
    });

    return Map<String, List<GroupePersonne>>.fromEntries(entrees);
  }

  List<GroupePersonne> _regrouperPersonnesParNom(
    List<Personne> personnes,
  ) {
    final groupesParNom = <String, List<Personne>>{};

    for (final personne in personnes) {
      final cle = personne.nom.trim().toLowerCase();
      groupesParNom.putIfAbsent(cle, () => <Personne>[]).add(personne);
    }

    final groupes = groupesParNom.values.map((lignes) {
      lignes.sort(
        (a, b) => a.ordreAffichage.compareTo(b.ordreAffichage),
      );

      final personnePrincipale = lignes.first;
      final fonctions = <String>[];

      for (final ligne in lignes) {
        final fonction = ligne.fonction.trim();

        if (fonction.isNotEmpty &&
            !fonctions.any(
              (element) => element.toLowerCase() == fonction.toLowerCase(),
            )) {
          fonctions.add(fonction);
        }
      }

      return GroupePersonne(
        personne: personnePrincipale,
        fonctions: fonctions,
      );
    }).toList();

    groupes.sort(
      (a, b) => a.personne.ordreAffichage.compareTo(
        b.personne.ordreAffichage,
      ),
    );

    return groupes;
  }

  IconData _iconeCategorie(String categorie) {
    final valeur = categorie.toLowerCase();

    if (valeur.contains('bureau')) {
      return Icons.account_balance_outlined;
    }

    if (valeur.contains('conseil')) {
      return Icons.groups_2_outlined;
    }

    if (valeur.contains('scientifique') ||
        valeur.contains('technique')) {
      return Icons.biotech_outlined;
    }

    return Icons.groups_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('La SMBP'),
      ),
      body: FutureBuilder<List<Personne>>(
        future: _futurePersonnes,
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
                setState(_chargerPersonnes);
              },
            );
          }

          final personnes = snapshot.data ?? const <Personne>[];

          if (personnes.isEmpty) {
            return RefreshIndicator(
              onRefresh: _actualiser,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 160),
                  Icon(
                    Icons.group_off_outlined,
                    size: 64,
                  ),
                  SizedBox(height: 16),
                  Center(
                    child: Text('Aucun membre à afficher.'),
                  ),
                ],
              ),
            );
          }

          final groupes = _regrouperParCategorie(personnes);

          return RefreshIndicator(
            onRefresh: _actualiser,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
              children: [
                _EnteteSmbp(
                  nombrePersonnes: personnes.length,
                ),
                const SizedBox(height: 18),
                ...groupes.entries.map(
                  (entree) => _SectionCategorie(
                    titre: entree.key,
                    icone: _iconeCategorie(entree.key),
                    personnes: entree.value,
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

class GroupePersonne {
  final Personne personne;
  final List<String> fonctions;

  const GroupePersonne({
    required this.personne,
    required this.fonctions,
  });
}

class _EnteteSmbp extends StatelessWidget {
  final int nombrePersonnes;

  const _EnteteSmbp({
    required this.nombrePersonnes,
  });

  @override
  Widget build(BuildContext context) {
    const vertForet = Color(0xFF244D3B);
    const vertMousse = Color(0xFF5E7F66);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            vertForet,
            vertMousse,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 82,
                height: 82,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/smbp.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.park_outlined,
                      color: vertForet,
                      size: 42,
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Société Mycologique',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      'et Botanique du Périgord',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: 7),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Siège social : Mairie de Chantérac',
                          style: TextStyle(
                            color: Color(0xFFE8F0EB),
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                        SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.language,
                              color: Colors.white,
                              size: 14,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'www.smbp24.fr',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _PastilleEntete(
                  icon: Icons.groups_2_outlined,
                  texte:
                      '$nombrePersonnes membre${nombrePersonnes > 1 ? 's' : ''}',
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: _PastilleEntete(
                  icon: Icons.biotech_outlined,
                  texte: 'Mycologie & botanique',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PastilleEntete extends StatelessWidget {
  final IconData icon;
  final String texte;

  const _PastilleEntete({
    required this.icon,
    required this.texte,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 18,
            color: Colors.white,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              texte,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCategorie extends StatelessWidget {
  final String titre;
  final IconData icone;
  final List<GroupePersonne> personnes;

  const _SectionCategorie({
    required this.titre,
    required this.icone,
    required this.personnes,
  });

  @override
  Widget build(BuildContext context) {
    const vertForet = Color(0xFF244D3B);
    const vertClair = Color(0xFFE8F0EB);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE4EAE6),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ExpansionTile(
          initiallyExpanded: titre.toLowerCase() == 'bureau',
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          collapsedBackgroundColor: Colors.white,
          backgroundColor: const Color(0xFFFBFCFB),
          iconColor: vertForet,
          collapsedIconColor: vertForet,
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: vertClair,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icone,
              color: vertForet,
              size: 25,
            ),
          ),
          title: Text(
            titre,
            style: const TextStyle(
              color: Color(0xFF243129),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Text(
              'Appuyer pour afficher les membres',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF6F7C73),
              ),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                constraints: const BoxConstraints(
                  minWidth: 30,
                  minHeight: 30,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: vertClair,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${personnes.length}',
                  style: const TextStyle(
                    color: vertForet,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more),
            ],
          ),
          children: personnes
              .map(
                (groupe) => CartePersonne(
                  personne: groupe.personne,
                  fonctions: groupe.fonctions,
                ),
              )
              .toList(growable: false),
        ),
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
              'Impossible de charger les membres de la SMBP.',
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
