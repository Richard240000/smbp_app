import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class PdfCacheService {
  PdfCacheService._();

  static Future<File?> fichierEnCache({
    required int documentId,
    required String url,
  }) async {
    final fichier = await _fichierLocal(
      documentId: documentId,
      url: url,
    );

    if (await fichier.exists()) {
      final taille = await fichier.length();

      if (taille > 0) {
        return fichier;
      }

      await fichier.delete();
    }

    return null;
  }

  static Future<File> obtenirOuTelecharger({
    required int documentId,
    required String url,
  }) async {
    final fichierExistant = await fichierEnCache(
      documentId: documentId,
      url: url,
    );

    if (fichierExistant != null) {
      return fichierExistant;
    }

    final uri = Uri.tryParse(url);

    if (uri == null || !uri.hasScheme) {
      throw const PdfCacheException(
        'L’adresse du PDF est invalide.',
      );
    }

    try {
      final reponse = await http
          .get(uri)
          .timeout(const Duration(seconds: 30));

      if (reponse.statusCode != 200) {
        throw PdfCacheException(
          'Le serveur a renvoyé le code ${reponse.statusCode}.',
        );
      }

      if (reponse.bodyBytes.isEmpty) {
        throw const PdfCacheException(
          'Le fichier PDF téléchargé est vide.',
        );
      }

      final fichier = await _fichierLocal(
        documentId: documentId,
        url: url,
      );

      await fichier.writeAsBytes(
        reponse.bodyBytes,
        flush: true,
      );

      return fichier;
    } on PdfCacheException {
      rethrow;
    } catch (_) {
      throw const PdfCacheException(
        'Le document n’est pas disponible hors connexion. '
        'Ouvrez-le une première fois avec une connexion réseau.',
      );
    }
  }

  static Future<File> _fichierLocal({
    required int documentId,
    required String url,
  }) async {
    final dossierApplication =
        await getApplicationDocumentsDirectory();

    final dossierPdf = Directory(
      '${dossierApplication.path}${Platform.pathSeparator}smbp_pdfs',
    );

    if (!await dossierPdf.exists()) {
      await dossierPdf.create(recursive: true);
    }

    final uri = Uri.tryParse(url);
    final nomServeur =
        uri != null && uri.pathSegments.isNotEmpty
            ? uri.pathSegments.last
            : 'document.pdf';

    final nomNettoye = _nettoyerNomFichier(nomServeur);
    final nomFinal = nomNettoye.toLowerCase().endsWith('.pdf')
        ? '${documentId}_$nomNettoye'
        : '${documentId}_$nomNettoye.pdf';

    return File(
      '${dossierPdf.path}${Platform.pathSeparator}$nomFinal',
    );
  }

  static String _nettoyerNomFichier(String nom) {
    final resultat = nom
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');

    return resultat.isEmpty ? 'document.pdf' : resultat;
  }
}

class PdfCacheException implements Exception {
  final String message;

  const PdfCacheException(this.message);

  @override
  String toString() => message;
}
