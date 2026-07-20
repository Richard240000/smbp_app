class Sortie {
  final int id;
  final int annee;
  final DateTime dateDebut;
  final DateTime? dateFin;
  final String? heureDebut;
  final String intituleSource;
  final String categorie;
  final bool pedagogique;
  final String? lieuRendezVous;
  final String? ville;
  final String? responsables;
  final String? responsableIdentification;
  final String? inscription;
  final String? piqueNique;
  final String? commentaire;
  final String? image;

  const Sortie({
    required this.id,
    required this.annee,
    required this.dateDebut,
    required this.dateFin,
    required this.heureDebut,
    required this.intituleSource,
    required this.categorie,
    required this.pedagogique,
    required this.lieuRendezVous,
    required this.ville,
    required this.responsables,
    required this.responsableIdentification,
    required this.inscription,
    required this.piqueNique,
    required this.commentaire,
    required this.image,
  });

  factory Sortie.fromJson(Map<String, dynamic> json) {
    final dateDebut = DateTime.tryParse(
      (json['date_debut'] ?? '').toString(),
    );

    if (dateDebut == null) {
      throw const FormatException('Date de début absente ou invalide.');
    }

    final dateFinTexte = _nullableString(json['date_fin']);

    return Sortie(
      id: _toInt(json['id']),
      annee: _toInt(json['annee']),
      dateDebut: dateDebut,
      dateFin: dateFinTexte == null ? null : DateTime.tryParse(dateFinTexte),
      heureDebut: _nullableString(json['heure_debut']),
      intituleSource: (json['intitule_source'] ?? '').toString().trim(),
      categorie: (json['categorie'] ?? '').toString().trim(),
      pedagogique: _toBool(json['pedagogique']),
      lieuRendezVous: _nullableString(json['lieu_rendez_vous']),
      ville: _nullableString(json['ville']),
      responsables: _nullableString(json['responsables']),
      responsableIdentification:
          _nullableString(json['responsable_identification']),
      inscription: _nullableString(json['inscription']),
      piqueNique: _nullableString(json['pique_nique']),
      commentaire: _nullableString(json['commentaire']),
      image: _nullableString(json['image']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    return value == 1 || value?.toString() == '1';
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;

    final texte = value.toString().trim();
    return texte.isEmpty ? null : texte;
  }
}
