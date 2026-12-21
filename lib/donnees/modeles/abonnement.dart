import '../../configuration/constantes.dart';

/// État de l'abonnement d'un mécanicien.
///
/// En base, le statut « essai gratuit » est stocké sous le nom
/// 'gratuit' (énumération créée à l'étape 1). Le statut
/// « expire bientôt » n'est pas stocké : il est calculé à partir
/// des jours restants (voir [Abonnement.estExpireBientot]).
enum StatutAbonnement {
  essai,
  actif,
  expire;

  static StatutAbonnement depuisTexte(String valeur) {
    switch (valeur) {
      case 'actif':
        return StatutAbonnement.actif;
      case 'expire':
        return StatutAbonnement.expire;
      case 'gratuit':
      case 'essai':
      default:
        return StatutAbonnement.essai;
    }
  }

  String versTexte() {
    switch (this) {
      case StatutAbonnement.essai:
        return 'gratuit';
      case StatutAbonnement.actif:
        return 'actif';
      case StatutAbonnement.expire:
        return 'expire';
    }
  }
}

/// Abonnement lié à un mécanicien.
class Abonnement {
  const Abonnement({
    required this.id,
    required this.mecanicienId,
    required this.statut,
    required this.dateDebut,
    required this.dateFin,
    required this.plan,
    required this.prixFcfa,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String mecanicienId;
  final StatutAbonnement statut;
  final DateTime dateDebut;
  final DateTime? dateFin;

  /// Nom du plan (pour l'instant, uniquement « mensuel »).
  final String plan;

  /// Prix mensuel en FCFA au moment de l'abonnement : 2 000
  /// (moto), 4 500 (voiture) ou 6 500 (camion).
  final int prixFcfa;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Nombre de jours restants avant la date de fin (0 le jour
  /// même, négatif si la date de fin est passée).
  int get joursRestants {
    final DateTime? fin = dateFin;

    if (fin == null) {
      return 3650;
    }

    final DateTime maintenant = DateTime.now();
    final DateTime aujourdHui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );
    final DateTime finJour = DateTime(
      fin.year,
      fin.month,
      fin.day,
    );

    return finJour.difference(aujourdHui).inDays;
  }

  /// Vrai si l'abonnement permet encore d'apparaître sur la carte :
  /// essai gratuit ou abonnement payé, avec une date de fin qui
  /// n'est pas passée.
  bool get estActif {
    return statut != StatutAbonnement.expire &&
        joursRestants >= 0;
  }

  /// Vrai si l'abonnement est actif mais se termine bientôt
  /// (7 jours ou moins, voir ConstantesApplication).
  bool get estExpireBientot {
    return estActif &&
        joursRestants <=
            ConstantesApplication.seuilExpireBientotJours;
  }

  factory Abonnement.depuisMap(Map<String, dynamic> map) {
    return Abonnement(
      id: map['id'] as String,
      mecanicienId: map['mecanicien_id'] as String,
      statut: StatutAbonnement.depuisTexte(
        map['statut'] as String? ?? 'gratuit',
      ),
      dateDebut: DateTime.parse(map['date_debut'] as String),
      dateFin: map['date_fin'] == null
          ? null
          : DateTime.parse(map['date_fin'] as String),
      plan: map['plan'] as String? ?? 'mensuel',
      prixFcfa: (map['prix_fcfa'] as num?)?.toInt() ?? 2000,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> versMap() {
    return <String, dynamic>{
      'id': id,
      'mecanicien_id': mecanicienId,
      'statut': statut.versTexte(),
      'date_debut': dateDebut.toIso8601String(),
      'date_fin': dateFin?.toIso8601String(),
      'plan': plan,
      'prix_fcfa': prixFcfa,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
