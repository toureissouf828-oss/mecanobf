import 'package:supabase_flutter/supabase_flutter.dart';

import '../modeles/mecanicien.dart';

/// Filtres utilisés pour la recherche.
class FiltresMecaniciens {
  const FiltresMecaniciens({
    this.recherche = '',
    this.specialite,
    this.ouvertMaintenant = false,
  });

  final String recherche;
  final String? specialite;
  final bool ouvertMaintenant;
}

/// Service de consultation et de modification des mécaniciens.
class ServiceMecaniciens {
  ServiceMecaniciens({
    SupabaseClient? client,
  }) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Récupère les mécaniciens autour d'une position.
  ///
  /// La fonction `mecaniciens_a_proximite` (migration 006) ne
  /// retourne déjà que les mécaniciens vérifiés, avec position
  /// confirmée et abonnement actif (essai gratuit ou abonnement
  /// payé, date de fin non passée). Le filtre local sur
  /// `abonnementActif`, `estVerifie` et `positionConfirmee`
  /// ci-dessous est une seconde sécurité, au cas où la fonction
  /// SQL serait remplacée par une lecture directe de la table.
  Future<List<Mecanicien>> obtenirMecaniciensProches({
    required double latitude,
    required double longitude,
    double rayonKm = 50,
    FiltresMecaniciens filtres =
        const FiltresMecaniciens(),
  }) async {
    final dynamic resultat = await _client.rpc(
      'mecaniciens_a_proximite',
      params: <String, dynamic>{
        'latitude_client': latitude,
        'longitude_client': longitude,
        'rayon_km': rayonKm,
        'specialite_recherchee': filtres.specialite,
        'seulement_disponibles': false,
      },
    );

    if (resultat is! List) {
      return <Mecanicien>[];
    }

    final List<Mecanicien> mecaniciens = resultat
        .whereType<Map>()
        .map(
          (Map valeur) => Mecanicien.depuisMap(
            Map<String, dynamic>.from(valeur),
          ),
        )
        .toList();

    return appliquerFiltres(mecaniciens, filtres);
  }

  /// Applique les filtres de recherche locaux.
  List<Mecanicien> appliquerFiltres(
    List<Mecanicien> mecaniciens,
    FiltresMecaniciens filtres,
  ) {
    final String recherche =
        filtres.recherche.trim().toLowerCase();

    final List<Mecanicien> resultat = mecaniciens.where(
      (Mecanicien mecanicien) {
        // Un mécanicien dont l'abonnement est expiré ne doit plus
        // apparaître sur la carte ni dans la liste.
        if (!mecanicien.abonnementActif) {
          return false;
        }

        // Étape 10 : un mécanicien n'apparaît que s'il est
        // vérifié par l'IA et si sa position a été confirmée
        // au garage. Un compte 'en_attente', 'a_verifier' ou
        // 'refuse', ou sans position confirmée, est invisible
        // pour les clients, même si son abonnement est actif.
        if (!mecanicien.estVerifie) {
          return false;
        }

        if (!mecanicien.positionConfirmee) {
          return false;
        }

        final bool correspondRecherche =
            recherche.isEmpty ||
                mecanicien.nomAffiche
                    .toLowerCase()
                    .contains(recherche) ||
                mecanicien.adresse
                    .toLowerCase()
                    .contains(recherche);

        final bool correspondSpecialite =
            filtres.specialite == null ||
                mecanicien.possedeSpecialite(
                  filtres.specialite!,
                );

        final bool correspondOuverture =
            !filtres.ouvertMaintenant ||
                mecanicien.estDisponibleMaintenant();

        return correspondRecherche &&
            correspondSpecialite &&
            correspondOuverture;
      },
    ).toList();

    resultat.sort(
      (Mecanicien premier, Mecanicien second) {
        return (premier.distanceKm ?? double.maxFinite)
            .compareTo(
          second.distanceKm ?? double.maxFinite,
        );
      },
    );

    return resultat;
  }

  /// Trouve le mécanicien le plus proche et disponible.
  ///
  /// La disponibilité utilisée est la disponibilité calculée
  /// (étape 11) : mode automatique (dans les horaires) ou
  /// mode manuel (l'interrupteur du mécanicien).
  Mecanicien? trouverLePlusAdapte(
    List<Mecanicien> mecaniciens,
  ) {
    if (mecaniciens.isEmpty) {
      return null;
    }

    final List<Mecanicien> disponibles = mecaniciens
        .where(
          (Mecanicien mecanicien) =>
              mecanicien.estDisponibleMaintenant(),
        )
        .toList();

    if (disponibles.isNotEmpty) {
      _trierParDistance(disponibles);
      return disponibles.first;
    }

    _trierParDistance(mecaniciens);
    return mecaniciens.first;
  }

  /// Récupère le profil mécanicien de l'utilisateur connecté.
  Future<Mecanicien?> obtenirMecanicienConnecte() async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      return null;
    }

    final Map<String, dynamic>? resultat = await _client
        .from('mecaniciens')
        .select()
        .eq('id', utilisateur.id)
        .maybeSingle();

    if (resultat == null) {
      return null;
    }

    return Mecanicien.depuisMap(resultat);
  }

  /// Modifie les informations du mécanicien connecté.
  ///
  /// Les paramètres de disponibilité (étape 11) sont
  /// facultatifs : quand ils sont donnés, ils sont
  /// enregistrés en même temps que le reste du profil.
  /// 'estDisponible' reste obligatoire : l'écran des
  /// paramètres y met la disponibilité effective calculée
  /// au moment de l'enregistrement, pour que la colonne
  /// 'est_disponible' reste cohérente avec le nouveau
  /// réglage (les anciennes lectures l'utilisent encore).
  Future<Mecanicien> modifierProfil({
    required String nomGarage,
    required String? nomMecanicien,
    required String telephone,
    required String adresse,
    required List<String> specialites,
    required Map<String, dynamic> horaires,
    required bool estDisponible,
    String? modeDisponibilite,
    String? heureOuverture,
    String? heureFermeture,
    bool? disponibleManuel,
  }) async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      throw const AuthException(
        'Vous devez être connecté.',
      );
    }

    if (specialites.isEmpty) {
      throw const PostgrestException(
        message: 'Sélectionnez au moins une spécialité.',
      );
    }

    final Map<String, dynamic> donnees =
        <String, dynamic>{
      'nom_garage': nomGarage.trim(),
      'nom_mecanicien':
          nomMecanicien?.trim().isEmpty == true
              ? null
              : nomMecanicien?.trim(),
      'telephone': telephone.trim(),
      'adresse': adresse.trim(),
      'specialites': specialites,
      'horaires': horaires,
      'est_disponible': estDisponible,
    };

    if (modeDisponibilite != null) {
      donnees['mode_disponibilite'] = modeDisponibilite;
    }

    if (heureOuverture != null) {
      donnees['heure_ouverture'] = heureOuverture;
    }

    if (heureFermeture != null) {
      donnees['heure_fermeture'] = heureFermeture;
    }

    if (disponibleManuel != null) {
      donnees['disponible_manuel'] = disponibleManuel;
    }

    final Map<String, dynamic> resultat = await _client
        .from('mecaniciens')
        .update(donnees)
        .eq('id', utilisateur.id)
        .select()
        .single();

    return Mecanicien.depuisMap(resultat);
  }

  /// Enregistre la position captée sur place et la marque comme
  /// confirmée (étape 10, étape 3 du parcours).
  ///
  /// Appelée par l'écran de confirmation de position, après que
  /// le mécanicien a appuyé sur le bouton à son garage. La date
  /// de confirmation est écrite en même temps que la position :
  /// c'est elle qui prouve que le garage existe à cet endroit.
  /// Si le compte est vérifié, le mécanicien apparaît alors sur
  /// la carte et dans la liste.
  Future<Mecanicien> confirmerPosition({
    required double latitude,
    required double longitude,
  }) async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      throw const AuthException(
        'Vous devez être connecté.',
      );
    }

    final Map<String, dynamic> resultat = await _client
        .from('mecaniciens')
        .update(<String, dynamic>{
          'latitude': latitude,
          'longitude': longitude,
          'position_confirmee': true,
          'date_confirmation_position':
              DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', utilisateur.id)
        .select()
        .single();

    return Mecanicien.depuisMap(resultat);
  }

  /// Modifie uniquement la position GPS du mécanicien connecté.
  ///
  /// La position est toujours capturée par le GPS du téléphone,
  /// quand le mécanicien est à son lieu de travail. Il n'y a pas
  /// de saisie manuelle des coordonnées : c'est un choix volontaire
  /// pour éviter les erreurs et les fausses positions.
  ///
  /// Depuis l'étape 10, une mise à jour de position re-confirme
  /// la position : la position est de nouveau marquée comme
  /// confirmée sur place, avec la date du jour.
  Future<Mecanicien> modifierPosition({
    required double latitude,
    required double longitude,
  }) async {
    return confirmerPosition(
      latitude: latitude,
      longitude: longitude,
    );
  }

  void _trierParDistance(List<Mecanicien> mecaniciens) {
    mecaniciens.sort(
      (Mecanicien premier, Mecanicien second) {
        return (premier.distanceKm ?? double.maxFinite)
            .compareTo(
          second.distanceKm ?? double.maxFinite,
        );
      },
    );
  }
}
