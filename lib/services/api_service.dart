import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/personne.dart';
import '../models/sortie.dart';
import 'cache_service.dart';

class ApiService {
  ApiService._();

  static const String baseUrl = 'https://www.association-sarrazi.fr/smbp';

  static Future<List<Sortie>> chargerSorties({
    int? annee,
    String? categorie,
    String? ville,
    bool? pedagogique,
    bool forcerReseau = false,
  }) async {
    final parametres = <String, String>{};

    if (annee != null) {
      parametres['annee'] = annee.toString();
    }
    if (categorie != null && categorie.trim().isNotEmpty) {
      parametres['categorie'] = categorie.trim();
    }
    if (ville != null && ville.trim().isNotEmpty) {
      parametres['ville'] = ville.trim();
    }
    if (pedagogique != null) {
      parametres['pedagogique'] = pedagogique ? '1' : '0';
    }

    final cleCache = _cleCacheSorties(parametres);
    final donneesCache = await CacheService.lireListeJson(cleCache);

    if (!forcerReseau && donneesCache != null) {
      return _convertirSorties(donneesCache);
    }

    final uri = Uri.parse('$baseUrl/sorties_list.php').replace(
      queryParameters: parametres.isEmpty ? null : parametres,
    );

    try {
      final reponse = await http
          .get(
            uri,
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 8));

      if (reponse.statusCode != 200) {
        throw ApiException(
          'Le serveur a renvoyé le code ${reponse.statusCode}.',
        );
      }

      final dynamic contenu;
      try {
        contenu = jsonDecode(utf8.decode(reponse.bodyBytes));
      } on FormatException {
        throw const ApiException(
          'La réponse du serveur n’est pas un JSON valide.',
        );
      }

      if (contenu is! Map<String, dynamic>) {
        throw const ApiException(
          'Le format de la réponse du serveur est incorrect.',
        );
      }
      if (contenu['success'] != true) {
        throw ApiException(
          (contenu['message'] ?? 'Le chargement des sorties a échoué.')
              .toString(),
        );
      }

      final donnees = contenu['data'];
      if (donnees is! List) {
        throw const ApiException(
          'La liste des sorties est absente de la réponse.',
        );
      }

      await CacheService.ecrireListeJson(cleCache, donnees);

      return donnees
          .whereType<Map<String, dynamic>>()
          .map(Sortie.fromJson)
          .toList(growable: false);
    } catch (erreur) {
      if (donneesCache != null) {
        return _convertirSorties(donneesCache);
      }
      if (erreur is ApiException) {
        rethrow;
      }
      throw ApiException('Impossible de joindre le serveur : $erreur');
    }
  }

  static Future<List<Personne>> chargerPersonnes({
    String? categorie,
    bool actifsUniquement = true,
    bool forcerReseau = false,
  }) async {
    final parametres = <String, String>{};

    if (categorie != null && categorie.trim().isNotEmpty) {
      parametres['categorie'] = categorie.trim();
    }
    if (actifsUniquement) {
      parametres['actif'] = '1';
    }

    final cleCache = _cleCachePersonnes(parametres);
    final donneesCache = await CacheService.lireListeJson(cleCache);

    // Affichage immédiat du cache si disponible.
    if (!forcerReseau && donneesCache != null) {
      return _convertirPersonnes(
        donneesCache,
        actifsUniquement: actifsUniquement,
      );
    }

    final uri = Uri.parse('$baseUrl/personnes_list.php').replace(
      queryParameters: parametres.isEmpty ? null : parametres,
    );

    try {
      final reponse = await http
          .get(
            uri,
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 8));

      if (reponse.statusCode != 200) {
        throw ApiException(
          'Le serveur a renvoyé le code ${reponse.statusCode}.',
        );
      }

      final dynamic contenu;
      try {
        contenu = jsonDecode(utf8.decode(reponse.bodyBytes));
      } on FormatException {
        throw const ApiException(
          'La réponse du serveur n’est pas un JSON valide.',
        );
      }

      if (contenu is! Map<String, dynamic>) {
        throw const ApiException(
          'Le format de la réponse du serveur est incorrect.',
        );
      }

      if (contenu['success'] != true) {
        throw ApiException(
          (contenu['message'] ?? 'Le chargement des personnes a échoué.')
              .toString(),
        );
      }

      final donnees = contenu['data'];
      if (donnees is! List) {
        throw const ApiException(
          'La liste des personnes est absente de la réponse.',
        );
      }

      // Toute réponse serveur valide remplace le cache local.
      await CacheService.ecrireListeJson(
        cleCache,
        donnees,
      );

      return _convertirPersonnes(
        donnees
            .whereType<Map<String, dynamic>>()
            .toList(growable: false),
        actifsUniquement: actifsUniquement,
      );
    } catch (erreur) {
      // En cas d'absence de réseau ou d'erreur LWS,
      // on conserve la dernière version locale.
      if (donneesCache != null) {
        return _convertirPersonnes(
          donneesCache,
          actifsUniquement: actifsUniquement,
        );
      }

      if (erreur is ApiException) {
        rethrow;
      }

      throw ApiException(
        'Impossible de joindre le serveur : $erreur',
      );
    }
  }

  static String _cleCachePersonnes(
    Map<String, String> parametres,
  ) {
    final cles = parametres.keys.toList()..sort();
    final suffixe =
        cles.map((cle) => '$cle=${parametres[cle]}').join('&');

    return suffixe.isEmpty
        ? 'cache_personnes_toutes'
        : 'cache_personnes_$suffixe';
  }

  static List<Personne> _convertirPersonnes(
    List<Map<String, dynamic>> donnees, {
    required bool actifsUniquement,
  }) {
    final personnes = donnees
        .map(Personne.fromJson)
        .where(
          (personne) => !actifsUniquement || personne.actif,
        )
        .toList();

    personnes.sort(
      (a, b) => a.ordreAffichage.compareTo(b.ordreAffichage),
    );

    return List<Personne>.unmodifiable(personnes);
  }

  static String _cleCacheSorties(Map<String, String> parametres) {
    final cles = parametres.keys.toList()..sort();
    final suffixe = cles.map((cle) => '$cle=${parametres[cle]}').join('&');
    return suffixe.isEmpty ? 'cache_sorties_toutes' : 'cache_sorties_$suffixe';
  }

  static List<Sortie> _convertirSorties(
    List<Map<String, dynamic>> donnees,
  ) {
    return donnees.map(Sortie.fromJson).toList(growable: false);
  }
}

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}
