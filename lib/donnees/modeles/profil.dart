/// Type de compte dans MécanoBF.
enum TypeCompte {
  client,
  mecanicien;

  static TypeCompte depuisTexte(String valeur) {
    switch (valeur) {
      case 'mecanicien':
        return TypeCompte.mecanicien;
      case 'client':
      default:
        return TypeCompte.client;
    }
  }

  String versTexte() {
    switch (this) {
      case TypeCompte.client:
        return 'client';
      case TypeCompte.mecanicien:
        return 'mecanicien';
    }
  }
}

/// Profil général d'un utilisateur.
class Profil {
  const Profil({
    required this.id,
    required this.email,
    required this.nomComplet,
    required this.telephone,
    required this.typeCompte,
    required this.langue,
    required this.villePrincipale,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? email;
  final String nomComplet;
  final String? telephone;
  final TypeCompte typeCompte;
  final String langue;
  final String? villePrincipale;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Profil.depuisMap(Map<String, dynamic> map) {
    return Profil(
      id: map['id'] as String,
      email: map['email'] as String?,
      nomComplet: map['nom_complet'] as String? ?? '',
      telephone: map['telephone'] as String?,
      typeCompte: TypeCompte.depuisTexte(
        map['type_compte'] as String? ?? 'client',
      ),
      langue: map['langue'] as String? ?? 'fr',
      villePrincipale: map['ville_principale'] as String?,
      createdAt: _lireDate(
        map['created_at'],
      ),
      updatedAt: _lireDate(
        map['updated_at'],
      ),
    );
  }

  Map<String, dynamic> versMap() {
    return <String, dynamic>{
      'id': id,
      'email': email,
      'nom_complet': nomComplet,
      'telephone': telephone,
      'type_compte': typeCompte.versTexte(),
      'langue': langue,
      'ville_principale': villePrincipale,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  static DateTime _lireDate(dynamic valeur) {
    if (valeur is String) {
      final DateTime? date = DateTime.tryParse(valeur);

      if (date != null) {
        return date;
      }
    }

    return DateTime.now().toUtc();
  }
}
