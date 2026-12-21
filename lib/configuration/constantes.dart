/// Constantes générales de l'application MécanoBF.
class ConstantesApplication {
  const ConstantesApplication._();

  static const String nomApplication = 'MécanoBF';

  static const String pays = 'Burkina Faso';

  static const String francais = 'fr';
  static const String dioula = 'dyu';
  static const String moore = 'mos';

  static const List<String> languesDisponibles = <String>[
    francais,
    dioula,
    moore,
  ];

  static const List<String> specialitesDisponibles = <String>[
    'moto',
    'voiture',
    'camion',
  ];

  /// Position initiale approximative de Ouagadougou.
  ///
  /// Elle est uniquement utilisée comme position de secours avant
  /// l'autorisation GPS de l'utilisateur.
  static const double latitudeOuagadougou = 12.3714;
  static const double longitudeOuagadougou = -1.5197;

  /// Position initiale approximative de Bobo-Dioulasso.
  static const double latitudeBoboDioulasso = 11.1771;
  static const double longitudeBoboDioulasso = -4.2979;

  // ============================================================
  // Abonnements (étape 8) — À MODIFIER
  // ============================================================
  //
  // Prix mensuels en FCFA, selon la spécialité. Un mécanicien
  // peut avoir une, deux ou trois spécialités : il paie le prix
  // de sa spécialité la plus chère.
  // - moto seule : 2 000 FCFA par mois ;
  // - moto + voiture : 4 500 FCFA par mois ;
  // - avec camion (gros calibre) : 6 500 FCFA par mois.
  // Ces trois valeurs sont des prix de départ, à confirmer par
  // l'administrateur. Les mêmes montants sont utilisés dans la
  // migration 005 (essai gratuit et prix de l'abonnement).
  // Le paiement se fait par Mobile Money (Orange Money / Moov
  // Money) avec validation manuelle par l'administrateur. Il n'y
  // a pas d'intégration automatique à l'API Orange Money dans
  // cette étape : elle demandera un compte marchand.

  /// Prix mensuel en FCFA pour un mécanicien moto.
  static const int prixMensuelMotoFcfa = 2000;

  /// Prix mensuel en FCFA pour un mécanicien voiture.
  static const int prixMensuelVoitureFcfa = 4500;

  /// Prix mensuel en FCFA pour un mécanicien camion (gros calibre).
  static const int prixMensuelCamionFcfa = 6500;

  /// Durée de l'essai gratuit pour un nouveau mécanicien, en mois.
  static const int dureeEssaiGratuitMois = 2;

  /// En dessous de ce nombre de jours restants, l'abonnement est
  /// affiché « expire bientôt ».
  static const int seuilExpireBientotJours = 7;

  /// Prix mensuel en FCFA selon les spécialités du mécanicien :
  /// celui de sa spécialité la plus chère.
  static int prixMensuelPourSpecialites(
    List<String> specialites,
  ) {
    if (specialites.contains('camion')) {
      return prixMensuelCamionFcfa;
    }

    if (specialites.contains('voiture')) {
      return prixMensuelVoitureFcfa;
    }

    return prixMensuelMotoFcfa;
  }
}
