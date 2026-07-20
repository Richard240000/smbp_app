import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sortie.dart';

class ApiService {
  ApiService._();

  /*
   * À remplacer par l'adresse réelle de la maquette.
   *
   * Exemple :
   * https://votre-domaine/smbp
   */
  static const String baseUrl = 'https://www.association-sarrazi.fr/smbp';

  static Future<List<Sortie>> chargerSorties({
    int? annee,
    String? categorie,
    String? ville,
    bool? pedagogique,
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

    final uri = Uri.parse('$baseUrl/sorties_list.php').replace(
      queryParameters: parametres.isEmpty ? null : parametres,
    );

    final reponse = await http
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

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

    return donnees
        .whereType<Map<String, dynamic>>()
        .map(Sortie.fromJson)
        .toList(growable: false);
  }
}

class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}
