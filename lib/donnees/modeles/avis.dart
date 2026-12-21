/// Avis laissé par un client sur un mécanicien.
class Avis {
  const Avis({
    required this.id,
    required this.mecanicienId,
    required this.clientId,
    required this.note,
    required this.commentaire,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String mecanicienId;
  final String clientId;
  final int note;
  final String? commentaire;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Avis.depuisMap(Map<String, dynamic> map) {
    return Avis(
      id: map['id']?.toString() ?? '',
      mecanicienId: map['mecanicien_id']?.toString() ?? '',
      clientId: map['client_id']?.toString() ?? '',
      note: _lireEntier(map['note']),
      commentaire: map['commentaire']?.toString(),
      createdAt: _lireDate(map['created_at']),
      updatedAt: _lireDate(map['updated_at']),
    );
  }

  Map<String, dynamic> versMap() {
    return <String, dynamic>{
      'id': id,
      'mecanicien_id': mecanicienId,
      'client_id': clientId,
      'note': note,
      'commentaire': commentaire,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  static int _lireEntier(dynamic valeur) {
    if (valeur is int) {
      return valeur;
    }

    if (valeur is num) {
      return valeur.toInt();
    }

    return int.tryParse(valeur?.toString() ?? '') ?? 0;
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
