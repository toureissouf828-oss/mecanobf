/// État d'un paiement d'abonnement.
enum StatutPaiement {
  enAttente,
  valide,
  refuse;

  static StatutPaiement depuisTexte(String valeur) {
    switch (valeur) {
      case 'valide':
        return StatutPaiement.valide;
      case 'refuse':
        return StatutPaiement.refuse;
      case 'en_attente':
      default:
        return StatutPaiement.enAttente;
    }
  }

  String versTexte() {
    switch (this) {
      case StatutPaiement.enAttente:
        return 'en_attente';
      case StatutPaiement.valide:
        return 'valide';
      case StatutPaiement.refuse:
        return 'refuse';
    }
  }
}

/// Paiement Mobile Money d'un abonnement, en attente de validation
/// manuelle par l'administrateur.
class PaiementAbonnement {
  const PaiementAbonnement({
    required this.id,
    required this.mecanicienId,
    required this.abonnementId,
    required this.montantFcfa,
    required this.numeroMobileMoney,
    required this.operateur,
    required this.referenceTransaction,
    required this.statut,
    required this.validePar,
    required this.dateValidation,
    required this.nomGarage,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String mecanicienId;
  final String? abonnementId;

  /// Montant payé en FCFA (2 000, 4 500 ou 6 500 selon la
  /// spécialité la plus chère du mécanicien).
  final int montantFcfa;

  /// Numéro Mobile Money avec lequel le paiement a été fait.
  final String numeroMobileMoney;

  /// « Orange Money » ou « Moov Money ».
  final String operateur;

  /// Référence de la transaction reçue par SMS après le paiement.
  final String referenceTransaction;

  final StatutPaiement statut;

  /// Id de l'administrateur qui a validé ou refusé, le cas échéant.
  final String? validePar;

  final DateTime? dateValidation;

  /// Nom du garage (jointure avec la table mecaniciens, affichage
  /// seulement, pour l'écran de validation).
  final String? nomGarage;

  final DateTime createdAt;
  final DateTime updatedAt;

  factory PaiementAbonnement.depuisMap(Map<String, dynamic> map) {
    final dynamic mecaniciens = map['mecaniciens'];
    String? nomGarage;

    if (mecaniciens is Map) {
      nomGarage = Map<String, dynamic>.from(mecaniciens)[
              'nom_garage']
          as String?;
    }

    return PaiementAbonnement(
      id: map['id'] as String,
      mecanicienId: map['mecanicien_id'] as String,
      abonnementId: map['abonnement_id'] as String?,
      montantFcfa: (map['montant_fcfa'] as num).toInt(),
      numeroMobileMoney: map['numero_mobile_money'] as String,
      operateur: map['operateur'] as String? ?? 'Orange Money',
      referenceTransaction:
          map['reference_transaction'] as String,
      statut: StatutPaiement.depuisTexte(
        map['statut'] as String? ?? 'en_attente',
      ),
      validePar: map['valide_par'] as String?,
      dateValidation: map['date_validation'] == null
          ? null
          : DateTime.parse(map['date_validation'] as String),
      nomGarage: nomGarage,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> versMap() {
    return <String, dynamic>{
      'id': id,
      'mecanicien_id': mecanicienId,
      'abonnement_id': abonnementId,
      'montant_fcfa': montantFcfa,
      'numero_mobile_money': numeroMobileMoney,
      'operateur': operateur,
      'reference_transaction': referenceTransaction,
      'statut': statut.versTexte(),
      'valide_par': validePar,
      'date_validation': dateValidation?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
