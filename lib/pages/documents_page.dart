import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/cache_service.dart';
import '../services/pdf_cache_service.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  static const String _endpoint =
      'https://www.association-sarrazi.fr/smbp/documents_list.php';

  static const Color _vertForet = Color(0xFF24513F);
  static const Color _vertClair = Color(0xFFEAF2EE);
  static const Color _texteSecondaire = Color(0xFF66736D);

  late Future<List<DocumentSmbp>> _documentsFuture;

  @override
  void initState() {
    super.initState();
    _documentsFuture = _chargerDocuments();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _actualiserDepuisServeurSilencieusement();
    });
  }

  static const String _cleCacheDocuments = 'cache_documents';

  Future<List<DocumentSmbp>> _chargerDocuments({
    bool forcerReseau = false,
  }) async {
    final donneesCache =
        await CacheService.lireListeJson(_cleCacheDocuments);

    if (!forcerReseau && donneesCache != null) {
      return _convertirEtTrierDocuments(donneesCache);
    }

    final uri = Uri.parse(_endpoint);

    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        throw Exception(
          'Erreur du serveur (${response.statusCode}).',
        );
      }

      final dynamic jsonDecodeResult = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (jsonDecodeResult is! Map<String, dynamic>) {
        throw Exception('Réponse du serveur invalide.');
      }

      final success = jsonDecodeResult['success'] == true;
      if (!success) {
        throw Exception(
          jsonDecodeResult['message']?.toString() ??
              'Impossible de charger les documents.',
        );
      }

      final data = jsonDecodeResult['data'];
      if (data is! List) {
        throw Exception(
          'La liste des documents est absente de la réponse.',
        );
      }

      await CacheService.ecrireListeJson(
        _cleCacheDocuments,
        data,
      );

      return _convertirEtTrierDocuments(
        data
            .whereType<Map<String, dynamic>>()
            .toList(growable: false),
      );
    } catch (erreur) {
      if (donneesCache != null) {
        return _convertirEtTrierDocuments(donneesCache);
      }

      rethrow;
    }
  }

  List<DocumentSmbp> _convertirEtTrierDocuments(
    List<Map<String, dynamic>> donnees,
  ) {
    final documents = donnees
        .map(DocumentSmbp.fromJson)
        .where((document) => document.actif)
        .toList();

    documents.sort((a, b) {
      final cmpCategorie =
          a.ordreCategorie.compareTo(b.ordreCategorie);

      if (cmpCategorie != 0) return cmpCategorie;

      final cmpAnnee =
          (b.annee ?? 0).compareTo(a.annee ?? 0);

      if (cmpAnnee != 0) return cmpAnnee;

      final cmpDate =
          (b.dateDocument ?? DateTime(1900)).compareTo(
        a.dateDocument ?? DateTime(1900),
      );

      if (cmpDate != 0) return cmpDate;

      final cmpOrdre =
          a.ordreAffichage.compareTo(b.ordreAffichage);

      if (cmpOrdre != 0) return cmpOrdre;

      return a.titre.compareTo(b.titre);
    });

    return documents;
  }

  Future<void> _actualiser() async {
    final documents = await _chargerDocuments(
      forcerReseau: true,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _documentsFuture = Future.value(documents);
    });
  }

  Future<void> _actualiserDepuisServeurSilencieusement() async {
    try {
      final documents = await _chargerDocuments(
        forcerReseau: true,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _documentsFuture = Future.value(documents);
      });
    } catch (_) {
      // Le cache déjà affiché reste utilisable hors connexion.
    }
  }

  Future<void> _ouvrirDocument(
    BuildContext context,
    DocumentSmbp document,
  ) async {
    final uri = Uri.tryParse(document.fichier);

    if (uri == null || !uri.hasScheme) {
      _afficherErreur(
        context,
        'L’adresse de ce document est invalide.',
      );
      return;
    }

    // Si le téléchargement local n'est pas autorisé,
    // on conserve le comportement d'ouverture externe.
    if (!document.telechargementAutorise) {
      try {
        final ouvertureReussie = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (!ouvertureReussie && context.mounted) {
          _afficherErreur(
            context,
            'Impossible d’ouvrir ce document.',
          );
        }
      } catch (_) {
        if (context.mounted) {
          _afficherErreur(
            context,
            'Ce document nécessite une connexion réseau.',
          );
        }
      }

      return;
    }

    try {
      final fichierExistant =
          await PdfCacheService.fichierEnCache(
        documentId: document.id,
        url: document.fichier,
      );

      if (fichierExistant == null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Téléchargement du document pour une consultation hors ligne…',
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }

      final fichier =
          fichierExistant ??
          await PdfCacheService.obtenirOuTelecharger(
            documentId: document.id,
            url: document.fichier,
          );

      final resultat = await OpenFilex.open(fichier.path);

      if (resultat.type != ResultType.done &&
          context.mounted) {
        _afficherErreur(
          context,
          'Impossible d’ouvrir le PDF sur cet appareil.',
        );
      }
    } on PdfCacheException catch (erreur) {
      if (context.mounted) {
        _afficherErreur(
          context,
          erreur.message,
        );
      }
    } catch (_) {
      if (context.mounted) {
        _afficherErreur(
          context,
          'Impossible d’ouvrir ce document.',
        );
      }
    }
  }

  void _afficherErreur(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Map<String, List<DocumentSmbp>> _regrouperParCategorie(
    List<DocumentSmbp> documents,
  ) {
    final groupes = <String, List<DocumentSmbp>>{};

    for (final document in documents) {
      groupes.putIfAbsent(document.categorie, () => []).add(document);
    }

    return groupes;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F7),
      appBar: AppBar(
        title: const Text('Documents'),
        backgroundColor: _vertForet,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: FutureBuilder<List<DocumentSmbp>>(
          future: _documentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _ErreurChargement(
                message: snapshot.error.toString(),
                onReessayer: _actualiser,
              );
            }

            final documents = snapshot.data ?? [];

            if (documents.isEmpty) {
              return RefreshIndicator(
                onRefresh: _actualiser,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120),
                    Icon(
                      Icons.folder_open_outlined,
                      size: 72,
                      color: _texteSecondaire,
                    ),
                    SizedBox(height: 18),
                    Center(
                      child: Text(
                        'Aucun document disponible.',
                        style: TextStyle(fontSize: 17, color: _texteSecondaire),
                      ),
                    ),
                  ],
                ),
              );
            }

            final groupes = _regrouperParCategorie(documents);

            return RefreshIndicator(
              onRefresh: _actualiser,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                children: [
                  _EnteteDocuments(nombreDocuments: documents.length),
                  const SizedBox(height: 22),
                  ...groupes.entries.map(
                    (entree) => _SectionCategorie(
                      categorie: entree.key,
                      documents: entree.value,
                      onOuvrir: (document) =>
                          _ouvrirDocument(context, document),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EnteteDocuments extends StatelessWidget {
  final int nombreDocuments;

  const _EnteteDocuments({required this.nombreDocuments});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _DocumentsPageState._vertForet,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.library_books_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bibliothèque documentaire',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$nombreDocuments document${nombreDocuments > 1 ? 's' : ''} disponible${nombreDocuments > 1 ? 's' : ''}',
                  style: const TextStyle(
                    color: Color(0xFFE7F0EB),
                    fontSize: 14,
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

class _SectionCategorie extends StatelessWidget {
  final String categorie;
  final List<DocumentSmbp> documents;
  final ValueChanged<DocumentSmbp> onOuvrir;

  const _SectionCategorie({
    required this.categorie,
    required this.documents,
    required this.onOuvrir,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.folder_outlined,
                color: _DocumentsPageState._vertForet,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  categorie,
                  style: const TextStyle(
                    color: _DocumentsPageState._vertForet,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _DocumentsPageState._vertClair,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${documents.length}',
                  style: const TextStyle(
                    color: _DocumentsPageState._vertForet,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ...documents.map(
            (document) => _CarteDocument(
              document: document,
              onTap: () => onOuvrir(document),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteDocument extends StatelessWidget {
  final DocumentSmbp document;
  final VoidCallback onTap;

  const _CarteDocument({required this.document, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final informations = <String>[
      if (document.dateDocument != null) _formaterDate(document.dateDocument!),
      if (document.auteur != null && document.auteur!.trim().isNotEmpty)
        document.auteur!.trim(),
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      elevation: 1.5,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(width: 6, color: _DocumentsPageState._vertForet),
              Padding(
                padding: const EdgeInsets.all(14),
                child: _MiniatureDocument(imageUrl: document.image),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        document.titre,
                        style: const TextStyle(
                          color: Color(0xFF20342B),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (informations.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          informations.join(' • '),
                          style: const TextStyle(
                            color: _DocumentsPageState._texteSecondaire,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      if (document.description != null &&
                          document.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          document.description!.trim(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _DocumentsPageState._texteSecondaire,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: _DocumentsPageState._vertForet,
                  size: 28,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formaterDate(DateTime date) {
    const mois = <String>[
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

    return '${mois[date.month - 1][0].toUpperCase()}${mois[date.month - 1].substring(1)} ${date.year}';
  }
}

class _MiniatureDocument extends StatelessWidget {
  final String? imageUrl;

  const _MiniatureDocument({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();

    if (url == null || url.isEmpty) {
      return const _IconePdf();
    }

    return Container(
      width: 70,
      height: 96,
      decoration: BoxDecoration(
        color: _DocumentsPageState._vertClair,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (context, _) => const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ),
        ),
        errorWidget: (context, _, __) => const _IconePdf(),
      ),
    );
  }
}

class _IconePdf extends StatelessWidget {
  const _IconePdf();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 96,
      decoration: BoxDecoration(
        color: _DocumentsPageState._vertClair,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.picture_as_pdf_outlined,
        color: _DocumentsPageState._vertForet,
        size: 32,
      ),
    );
  }
}

class _ErreurChargement extends StatelessWidget {
  final String message;
  final Future<void> Function() onReessayer;

  const _ErreurChargement({required this.message, required this.onReessayer});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 62,
              color: _DocumentsPageState._texteSecondaire,
            ),
            const SizedBox(height: 16),
            const Text(
              'Impossible de charger les documents.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _DocumentsPageState._texteSecondaire,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onReessayer,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                backgroundColor: _DocumentsPageState._vertForet,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DocumentSmbp {
  final int id;
  final String categorie;
  final int ordreCategorie;
  final String titre;
  final String? description;
  final String fichier;
  final String? image;
  final int? annee;
  final String? auteur;
  final DateTime? dateDocument;
  final int ordreAffichage;
  final bool telechargementAutorise;
  final bool actif;

  const DocumentSmbp({
    required this.id,
    required this.categorie,
    required this.ordreCategorie,
    required this.titre,
    required this.description,
    required this.fichier,
    required this.image,
    required this.annee,
    required this.auteur,
    required this.dateDocument,
    required this.ordreAffichage,
    required this.telechargementAutorise,
    required this.actif,
  });

  factory DocumentSmbp.fromJson(Map<String, dynamic> json) {
    return DocumentSmbp(
      id: _versInt(json['id']),
      categorie: _versTexte(
        json['categorie'],
        valeurParDefaut: 'Autres documents',
      ),
      ordreCategorie: _versInt(json['ordre_categorie'], valeurParDefaut: 999),
      titre: _versTexte(json['titre'], valeurParDefaut: 'Document'),
      description: _versTexteNullable(json['description']),
      fichier: _versTexte(json['fichier']),
      image: _versTexteNullable(json['image']),
      annee: _versIntNullable(json['annee']),
      auteur: _versTexteNullable(json['auteur']),
      dateDocument: _versDateNullable(json['date_document']),
      ordreAffichage: _versInt(json['ordre_affichage'], valeurParDefaut: 999),
      telechargementAutorise: _versBooleen(json['telechargement_autorise']),
      actif: _versBooleen(json['actif'], valeurParDefaut: true),
    );
  }

  static int _versInt(dynamic valeur, {int valeurParDefaut = 0}) {
    if (valeur is int) {
      return valeur;
    }

    return int.tryParse(valeur?.toString() ?? '') ?? valeurParDefaut;
  }

  static int? _versIntNullable(dynamic valeur) {
    if (valeur == null) {
      return null;
    }

    return int.tryParse(valeur.toString());
  }

  static String _versTexte(dynamic valeur, {String valeurParDefaut = ''}) {
    final texte = valeur?.toString().trim() ?? '';
    return texte.isEmpty ? valeurParDefaut : texte;
  }

  static String? _versTexteNullable(dynamic valeur) {
    final texte = valeur?.toString().trim() ?? '';
    return texte.isEmpty ? null : texte;
  }

  static DateTime? _versDateNullable(dynamic valeur) {
    final texte = valeur?.toString().trim() ?? '';
    if (texte.isEmpty) {
      return null;
    }

    return DateTime.tryParse(texte);
  }

  static bool _versBooleen(dynamic valeur, {bool valeurParDefaut = false}) {
    if (valeur == null) {
      return valeurParDefaut;
    }

    if (valeur is bool) {
      return valeur;
    }

    final texte = valeur.toString().toLowerCase();
    return texte == '1' || texte == 'true';
  }
}
