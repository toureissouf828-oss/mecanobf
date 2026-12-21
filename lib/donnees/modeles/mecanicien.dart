class Mecanicien {
  const Mecanicien({
    required this.id,
    required this.nomGarage,
    required this.nomMecanicien,
    required this.telephone,
    required this.adresse,
    required this.latitude,
    required this.longitude,
    required this.specialites,
    required this.horaires,
    required this.estDisponible,
    required this.estVisible,
    required this.abonnementActif,
    required this.noteMoyenne,
    required this.nombreAvis,
    required this.createdAt,
    required this.updatedAt,
    this.distanceKm,
    this.statutVerification = 'en_attente',
    this.photoGarageUrl,
    this.positionConfirmee = false,
    this.dateVerification,
    this.dateConfirmationPosition,
    this.motifRefus,
    this.resumeVerificationIa,
  });

  final String id;
  final String nomGarage;
  final String nomMecanicien;
  final String telephone;
  final String adresse;
  final double latitude;
  final double longitude;
  final List<String> specialites;
  final Map<String, dynamic> horaires;
  final bool estDisponible;
  final bool estVisible;
  final bool abonnementActif;
  final double noteMoyenne;
  final int nombreAvis;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double? distanceKm;

  /// Statut de vérification (étape 10) :
  /// 'en_attente' (parcours pas commencé ou en cours),
  /// 'verifie' (l'IA a confirmé qu'il est mécanicien),
  /// 'a_verifier' (l'administrateur doit regarder sa photo
  /// et ses réponses),
  /// 'refuse' (l'IA pense que ce n'est pas un mécanicien).
  final String statutVerification;

  /// Adresse du fichier de la photo du garage dans le
  /// stockage Supabase (dossier `photos-garages`).
  final String? photoGarageUrl;

  /// Vrai quand le mécanicien a appuyé sur le bouton de
  /// confirmation à son lieu de travail, avec le GPS et
  /// internet activés (étape 10, étape 3 du parcours).
  final bool positionConfirmee;

  final DateTime? dateVerification;
  final DateTime? dateConfirmationPosition;

  /// Raison du refus, quand le statut est 'refuse' :
  /// écrite par l'IA ou par l'administrateur.
  final String? motifRefus;

  /// Petit résumé de la vérification IA, pour
  /// l'administrateur.
  final String? resumeVerificationIa;

  /// Vrai quand le compte est vérifié par l'IA. Un compte
  /// vérifié devient visible sur la carte quand sa position
  /// est confirmée et que son abonnement est actif.
  bool get estVerifie => statutVerification == 'verifie';

  /// Le nom affiché : le nom du garage, ou le nom du
  /// mécanicien si le garage n'a pas de nom.
  String get nomAffiche {
    if (nomGarage.trim().isEmpty) {
      return nomMecanicien;
    }

    return nomGarage;
  }

  /// Vérifie si le mécanicien fait la spécialité demandée.
  /// Par exemple : 'moto', 'voiture' ou 'camion'.
  bool possedeSpecialite(String specialite) {
    return specialites.contains(specialite);
  }

  /// Vérifie si le mécanicien est ouvert en ce moment.
  ///
  /// Les horaires sont enregistrés par jour de la semaine :
  /// {'lundi': {'ouverture': '08:00', 'fermeture': '18:00'}}.
  /// Si le garage n'a pas d'horaires pour aujourd'hui,
  /// il est considéré comme fermé.
  bool estOuvertMaintenant([DateTime? maintenant]) {
    final DateTime date = maintenant ?? DateTime.now();

    // DateTime.weekday : 1 = lundi, 7 = dimanche.
    const List<String> nomsJours = <String>[
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche',
    ];

    final String jourActuel = nomsJours[date.weekday - 1];
    final dynamic horairesJour = horaires[jourActuel];

    if (horairesJour == null) {
      return false;
    }

    final Map<String, dynamic> jour =
        Map<String, dynamic>.from(
      horairesJour as Map<String, dynamic>,
    );

    final String? ouverture = jour['ouverture'] as String?;
    final String? fermeture = jour['fermeture'] as String?;

    if (ouverture == null || fermeture == null) {
      return false;
    }

    final int minutesOuverture = _heuresEnMinutes(ouverture);
    final int minutesFermeture = _heuresEnMinutes(fermeture);
    final int minutesActuelles = date.hour * 60 + date.minute;

    // Si la fermeture est après minuit (exemple : 08:00 à
    // 02:00), l'horaire traverse minuit.
    if (minutesFermeture < minutesOuverture) {
      return minutesActuelles >= minutesOuverture ||
          minutesActuelles <= minutesFermeture;
    }

    return minutesActuelles >= minutesOuverture &&
        minutesActuelles <= minutesFermeture;
  }

  /// Transforme une heure '08:30' en minutes depuis minuit.
  static int _heuresEnMinutes(String heure) {
    final List<String> parties = heure.split(':');
    final int heures = int.tryParse(parties.first) ?? 0;
    final int minutes =
        parties.length > 1 ? int.tryParse(parties[1]) ?? 0 : 0;

    return heures * 60 + minutes;
  }

  /// Crée un Mécanicien depuis une ligne de la table
  /// 'mecaniciens' de Supabase.
  factory Mecanicien.depuisMap(Map<String, dynamic> carte) {
    DateTime lireDate(dynamic valeur) {
      if (valeur == null) {
        return DateTime.now();
      }

      if (valeur is DateTime) {
        return valeur;
      }

      return DateTime.tryParse(valeur.toString()) ??
          DateTime.now();
    }

    DateTime? lireDateNullable(dynamic valeur) {
      if (valeur == null) {
        return null;
      }

      if (valeur is DateTime) {
        return valeur;
      }

      return DateTime.tryParse(valeur.toString());
    }

    final double latitude =
        (carte['latitude'] as num?)?.toDouble() ?? 0.0;
    final double longitude =
        (carte['longitude'] as num?)?.toDouble() ?? 0.0;

    return Mecanicien(
      id: carte['id'] as String? ?? '',
      nomGarage: carte['nom_garage'] as String? ?? '',
      nomMecanicien: carte['nom_mecanicien'] as String? ?? '',
      telephone: carte['telephone'] as String? ?? '',
      adresse: carte['adresse'] as String? ?? '',
      latitude: latitude,
      longitude: longitude,
      specialites: (carte['specialites'] as List<dynamic>?)
              ?.map((dynamic e) => e.toString())
              .toList() ??
          <String>[],
      horaires: (carte['horaires'] as Map<String, dynamic>?) ??
          <String, dynamic>{},
      estDisponible: carte['est_disponible'] as bool? ?? false,
      estVisible: carte['est_visible'] as bool? ?? false,
      abonnementActif:
          carte['abonnement_actif'] as bool? ?? false,
      noteMoyenne: (carte['note_moyenne'] as num?)
              ?.toDouble() ??
          0.0,
      nombreAvis: carte['nombre_avis'] as int? ?? 0,
      createdAt: lireDate(carte['created_at']),
      updatedAt: lireDate(carte['updated_at']),
      distanceKm:
          (carte['distance_km'] as num?)?.toDouble(),
      statutVerification:
          carte['statut_verification'] as String? ?? 'en_attente',
      photoGarageUrl: carte['photo_garage_url'] as String?,
      positionConfirmee:
          carte['position_confirmee'] as bool? ?? false,
      dateVerification:
          lireDateNullable(carte['date_verification']),
      dateConfirmationPosition: lireDateNullable(
        carte['date_confirmation_position'],
      ),
      motifRefus: carte['motif_refus'] as String?,
      resumeVerificationIa:
          carte['resume_verification_ia'] as String?,
    );
  }

  /// Transforme ce mécanicien en carte, pour l'enregistrer
  /// dans Supabase ou dans le cache hors-ligne.
  Map<String, dynamic> versMap() {
    return <String, dynamic>{
      'id': id,
      'nom_garage': nomGarage,
      'nom_mecanicien': nomMecanicien,
      'telephone': telephone,
      'adresse': adresse,
      'latitude': latitude,
      'longitude': longitude,
      'specialites': specialites,
      'horaires': horaires,
      'est_disponible': estDisponible,
      'est_visible': estVisible,
      'abonnement_actif': abonnementActif,
      'note_moyenne': noteMoyenne,
      'nombre_avis': nombreAvis,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'distance_km': distanceKm,
      'statut_verification': statutVerification,
      'photo_garage_url': photoGarageUrl,
      'position_confirmee': positionConfirmee,
      'date_verification': dateVerification?.toIso8601String(),
      'date_confirmation_position':
          dateConfirmationPosition?.toIso8601String(),
      'motif_refus': motifRefus,
      'resume_verification_ia': resumeVerificationIa,
    };
  }
}
