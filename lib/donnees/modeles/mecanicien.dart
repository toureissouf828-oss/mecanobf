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
    this.modeDisponibilite = 'manuel',
    this.heureOuverture = '07:00',
    this.heureFermeture = '18:00',
    this.disponibleManuel = true,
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

  /// Mode de disponibilité (étape 11), choisi par le
  /// mécanicien dans ses paramètres :
  /// - 'manuel' : un interrupteur « Je suis disponible » que
  ///   le mécanicien allume quand il arrive au travail et
  ///   éteint quand il part. Pour les horaires qui ne sont
  ///   pas fixes.
  /// - 'auto' : la disponibilité est calculée toute seule
  ///   à partir de l'heure d'ouverture et de l'heure de
  ///   fermeture.
  final String modeDisponibilite;

  /// Heure d'ouverture en mode automatique, au format
  /// 'HH:MM' (par exemple '07:00').
  final String heureOuverture;

  /// Heure de fermeture en mode automatique, au format
  /// 'HH:MM' (par exemple '18:00'). Si elle est avant ou
  /// égale à l'heure d'ouverture, l'intervalle passe
  /// minuit (par exemple 18:00 à 02:00).
  final String heureFermeture;

  /// Valeur de l'interrupteur « Je suis disponible » en
  /// mode manuel. Pour les mécaniciens déjà inscrits, elle
  /// reprend leur disponibilité actuelle (migration 007).
  final bool disponibleManuel;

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
  /// Par exemple : 'moto', 'voiture', 'camion', 'collage_chaud'
  /// ou 'lavage'.
  bool possedeSpecialite(String specialite) {
    return specialites.contains(specialite);
  }

  /// Vérifie si le mécanicien est ouvert en ce moment,
  /// d'après ses horaires par jour de la semaine.
  ///
  /// Conservé pour compatibilité : depuis l'étape 11, le
  /// filtre « Ouvert maintenant » et les badges affichés aux
  /// clients utilisent [estDisponibleMaintenant], qui suit
  /// le réglage choisi par le mécanicien (mode automatique
  /// ou manuel). Les horaires par jour restent affichés sur
  /// la fiche du mécanicien.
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

  /// Disponibilité calculée en ce moment, selon le réglage
  /// choisi par le mécanicien dans ses paramètres (étape 11).
  ///
  /// - Mode 'auto' : disponible quand l'heure actuelle est
  ///   dans l'intervalle [heureOuverture, heureFermeture].
  ///   Si la fermeture est avant ou égale à l'ouverture,
  ///   l'intervalle passe minuit (par exemple 18:00 à
  ///   02:00 : disponible de 18:00 à 02:00). Si l'ouverture
  ///   et la fermeture sont égales, le mécanicien est
  ///   disponible tout le temps.
  /// - Mode 'manuel' (ou tout autre valeur) : la valeur de
  ///   l'interrupteur « Je suis disponible ».
  bool estDisponibleMaintenant([DateTime? maintenant]) {
    return calculerDisponibilite(
      mode: modeDisponibilite,
      ouverture: heureOuverture,
      fermeture: heureFermeture,
      manuel: disponibleManuel,
      maintenant: maintenant,
    );
  }

  /// Calcule la disponibilité à un moment donné, à partir
  /// des valeurs brutes du réglage.
  ///
  /// Utilisée par [estDisponibleMaintenant] et par l'écran
  /// des paramètres, qui calcule la disponibilité effective
  /// avant d'enregistrer (pour garder la colonne
  /// 'est_disponible' cohérente avec le nouveau réglage).
  static bool calculerDisponibilite({
    required String mode,
    required String ouverture,
    required String fermeture,
    required bool manuel,
    DateTime? maintenant,
  }) {
    if (mode != 'auto') {
      return manuel;
    }

    final DateTime date = maintenant ?? DateTime.now();
    final int minutesOuverture = _heuresEnMinutes(ouverture);
    final int minutesFermeture = _heuresEnMinutes(fermeture);
    final int minutesActuelles = date.hour * 60 + date.minute;

    // Si la fermeture est avant ou égale à l'ouverture,
    // l'intervalle passe minuit (exemple : 18:00 à 02:00).
    if (minutesFermeture <= minutesOuverture) {
      return minutesActuelles >= minutesOuverture ||
          minutesActuelles <= minutesFermeture;
    }

    return minutesActuelles >= minutesOuverture &&
        minutesActuelles <= minutesFermeture;
  }

  /// Le prochain changement de disponibilité, en mode
  /// automatique uniquement.
  ///
  /// Retourne null en mode manuel (aucun changement prévu)
  /// et quand le réglage est incohérent. Sinon, retourne
  /// l'heure du changement ('HH:MM') et ce que devient le
  /// mécanicien à ce moment-là : disponible (il ouvre) ou
  /// indisponible (il ferme). L'intervalle d'ouverture est
  /// un seul bloc sur 24 heures, donc le prochain changement
  /// est toujours la fermeture quand il est disponible, et
  /// l'ouverture quand il ne l'est pas — même quand
  /// l'intervalle passe minuit.
  ProchainChangement? prochainChangement([
    DateTime? maintenant,
  ]) {
    if (modeDisponibilite != 'auto') {
      return null;
    }

    final bool disponible =
        estDisponibleMaintenant(maintenant);

    if (disponible) {
      return ProchainChangement(
        heure: heureFermeture,
        devientDisponible: false,
      );
    }

    return ProchainChangement(
      heure: heureOuverture,
      devientDisponible: true,
    );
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
      modeDisponibilite:
          carte['mode_disponibilite'] as String? ?? 'manuel',
      heureOuverture:
          carte['heure_ouverture'] as String? ?? '07:00',
      heureFermeture:
          carte['heure_fermeture'] as String? ?? '18:00',
      disponibleManuel:
          carte['disponible_manuel'] as bool? ??
              carte['est_disponible'] as bool? ??
              true,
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
      'mode_disponibilite': modeDisponibilite,
      'heure_ouverture': heureOuverture,
      'heure_fermeture': heureFermeture,
      'disponible_manuel': disponibleManuel,
    };
  }
}

/// Un changement de disponibilité à venir, en mode
/// automatique (étape 11).
///
/// [heure] est au format 'HH:MM' et [devientDisponible]
/// dit ce que devient le mécanicien à ce moment-là : vrai
/// quand il ouvre, faux quand il ferme.
class ProchainChangement {
  const ProchainChangement({
    required this.heure,
    required this.devientDisponible,
  });

  final String heure;
  final bool devientDisponible;
}
