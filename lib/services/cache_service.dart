import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  CacheService._();

  static Future<List<Map<String, dynamic>>?> lireListeJson(
    String cle,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final texte = preferences.getString(cle);

    if (texte == null || texte.trim().isEmpty) {
      return null;
    }

    try {
      final dynamic contenu = jsonDecode(texte);

      if (contenu is! List) {
        return null;
      }

      return contenu
          .whereType<Map>()
          .map((element) => Map<String, dynamic>.from(element))
          .toList(growable: false);
    } on FormatException {
      return null;
    }
  }

  static Future<void> ecrireListeJson(
    String cle,
    List<dynamic> donnees,
  ) async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(
      cle,
      jsonEncode(donnees),
    );

    await preferences.setString(
      '${cle}_date',
      DateTime.now().toIso8601String(),
    );
  }

  static Future<DateTime?> lireDateMiseAJour(
    String cle,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final texte = preferences.getString('${cle}_date');

    if (texte == null || texte.trim().isEmpty) {
      return null;
    }

    return DateTime.tryParse(texte);
  }

  static Future<void> supprimer(String cle) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(cle);
    await preferences.remove('${cle}_date');
  }
}
