class Personne {
  final int id;
  final String categorie;
  final String fonction;
  final String? discipline;
  final String nom;
  final String? telephone;
  final String? email;
  final String? photo;
  final String? presentation;
  final int ordreAffichage;
  final bool actif;

  Personne({
    required this.id,
    required this.categorie,
    required this.fonction,
    this.discipline,
    required this.nom,
    this.telephone,
    this.email,
    this.photo,
    this.presentation,
    required this.ordreAffichage,
    required this.actif,
  });

  factory Personne.fromJson(Map<String, dynamic> json) {
    return Personne(
      id: int.parse(json['id'].toString()),
      categorie: json['categorie'] ?? '',
      fonction: json['fonction'] ?? '',
      discipline: json['discipline'],
      nom: json['nom'] ?? '',
      telephone: json['telephone'],
      email: json['email'],
      photo: json['photo'],
      presentation: json['presentation'],
      ordreAffichage:
          int.tryParse(json['ordre_affichage'].toString()) ?? 0,
      actif: json['actif'].toString() == '1',
    );
  }
}