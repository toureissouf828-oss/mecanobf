import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../modeles/mecanicien.dart';
import '../modeles/profil.dart';

/// Résultat d'une inscription.
class ResultatInscription {
  const ResultatInscription({
    required this.utilisateur,
    required this.profil,
  });

  final User utilisateur;
  final Profil profil;
}

/// Service central de gestion de l'authentification.
class ServiceAuthentification {
  ServiceAuthentification({
    SupabaseClient? client,
  }) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  User? get utilisateurConnecte => _auth.currentUser;

  Session? get sessionActuelle => _auth.currentSession;

  Stream<AuthState> get changementsAuthentification {
    return _auth.onAuthStateChange;
  }

  /// Retourne le profil de l'utilisateur actuellement connecté.
  Future<Profil?> obtenirProfilConnecte() async {
    final User? utilisateur = utilisateurConnecte;

    if (utilisateur == null) {
      return null;
    }

    // Le profil est gardé sur l'appareil pour ouvrir l'application
    // sans réseau.
    final p = await SharedPreferences.getInstance();
    final String cle = 'profil_${utilisateur.id}';

    try {
      final Map<String, dynamic>? resultat = await _client
          .from('profils')
          .select()
          .eq('id', utilisateur.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));

      if (resultat == null) {
        return null;
      }

      await p.setString(cle, jsonEncode(resultat));
      return Profil.depuisMap(resultat);
    } catch (_) {
      final String? garde = p.getString(cle);
      if (garde != null) {
        return Profil.depuisMap(
          jsonDecode(garde) as Map<String, dynamic>,
        );
      }

      // Dernier repli hors-ligne : métadonnées déjà présentes dans la
      // session locale Supabase (jamais de blocage sur erreur réseau).
      final Map<String, dynamic>? meta =
          utilisateur.userMetadata;
      if (meta != null && meta.isNotEmpty) {
        final DateTime maintenant = DateTime.now().toUtc();
        return Profil(
          id: utilisateur.id,
          email: utilisateur.email,
          nomComplet: meta['nom_complet'] as String? ?? '',
          telephone: meta['telephone'] as String?,
          typeCompte: TypeCompte.depuisTexte(
            meta['type_compte'] as String? ?? 'client',
          ),
          langue: meta['langue'] as String? ?? 'fr',
          villePrincipale: meta['ville_principale'] as String?,
          createdAt: maintenant,
          updatedAt: maintenant,
        );
      }

      rethrow;
    }
  }

  /// Connecte un utilisateur avec son adresse e-mail et son mot de passe.
  Future<Profil> connecter({
    required String email,
    required String motDePasse,
  }) async {
    final AuthResponse reponse = await _auth.signInWithPassword(
      email: email.trim(),
      password: motDePasse,
    );

    if (reponse.user == null) {
      throw const AuthException(
        'Connexion impossible.',
      );
    }

    final Profil? profil = await obtenirProfilConnecte();

    if (profil == null) {
      throw const AuthException(
        'Le profil utilisateur est introuvable.',
      );
    }

    return profil;
  }

  /// Inscrit un client ou un mécanicien.
  ///
  /// Le profil général est créé automatiquement par le déclencheur
  /// PostgreSQL installé dans Supabase.
  ///
  /// Le profil mécanicien est ensuite créé dans la table mecaniciens.
  ///
  /// Depuis l'étape 10, la position n'est plus demandée à
  /// l'inscription : le mécanicien la confirme plus tard, à son
  /// garage (étape 3 du parcours). Le garage est créé avec
  /// [statutVerification] 'en_attente' et [positionConfirmee]
  /// faux : il est invisible pour les clients tant qu'il n'est
  /// pas vérifié et que sa position n'est pas confirmée.
  Future<ResultatInscription> inscrire({
    required String email,
    required String motDePasse,
    required String nomComplet,
    required String telephone,
    required TypeCompte typeCompte,
    required String langue,
    required String villePrincipale,

    // Champs spécifiques au mécanicien.
    String? nomGarage,
    String? nomMecanicien,
    String? adresse,
    double? latitude,
    double? longitude,
    List<String>? specialites,
    Map<String, dynamic>? horaires,
    bool estDisponible = false,
  }) async {
    final Map<String, dynamic> donneesUtilisateur = <String, dynamic>{
      'nom_complet': nomComplet.trim(),
      'telephone': telephone.trim(),
      'type_compte': typeCompte.versTexte(),
      'langue': langue,
      'ville_principale': villePrincipale.trim(),
    };

    final AuthResponse reponse = await _auth.signUp(
      email: email.trim(),
      password: motDePasse,
      data: donneesUtilisateur,
    );

    final User? utilisateur = reponse.user;

    if (utilisateur == null) {
      throw const AuthException(
        'Le compte n’a pas pu être créé.',
      );
    }

    /*
     * Si la confirmation e-mail est activée dans Supabase,
     * la session peut être nulle après signUp().
     *
     * Pour cette première version, l'inscription complète nécessite
     * une session immédiatement disponible, surtout pour créer le
     * profil dans la table mecaniciens.
     */
    if (reponse.session == null) {
      throw const AuthException(
        'Compte créé. Vérifiez votre e-mail puis connectez-vous. '
        'Pour tester l’inscription immédiate, désactivez temporairement '
        'la confirmation e-mail dans Supabase.',
      );
    }

    Profil? profil;

    // Le déclencheur PostgreSQL peut nécessiter un court instant.
    for (int tentative = 0; tentative < 5; tentative++) {
      profil = await obtenirProfilConnecte();

      if (profil != null) {
        break;
      }

      await Future<void>.delayed(
        const Duration(milliseconds: 300),
      );
    }

    if (profil == null) {
      throw const AuthException(
        'Le compte a été créé, mais le profil n’a pas été trouvé.',
      );
    }

    if (typeCompte == TypeCompte.mecanicien) {
      await _creerProfilMecanicien(
        utilisateurId: utilisateur.id,
        nomGarage: nomGarage!,
        nomMecanicien: nomMecanicien,
        telephone: telephone,
        adresse: adresse!,
        latitude: latitude,
        longitude: longitude,
        specialites: specialites!,
        horaires: horaires ?? <String, dynamic>{},
        estDisponible: estDisponible,
      );
    }

    return ResultatInscription(
      utilisateur: utilisateur,
      profil: profil,
    );
  }

  /// Crée le profil mécanicien dans la table 'mecaniciens'.
  ///
  /// Sans position à l'inscription (étape 10), latitude et
  /// longitude restent à null : le garage n'apparaîtra pas sur
  /// la carte tant que sa position n'est pas confirmée sur
  /// place. Le statut de vérification commence à 'en_attente'.
  Future<void> _creerProfilMecanicien({
    required String utilisateurId,
    required String nomGarage,
    required String? nomMecanicien,
    required String telephone,
    required String adresse,
    required double? latitude,
    required double? longitude,
    required List<String> specialites,
    required Map<String, dynamic> horaires,
    required bool estDisponible,
  }) async {
    await _client.from('mecaniciens').insert(<String, dynamic>{
      'id': utilisateurId,
      'nom_garage': nomGarage.trim(),
      'nom_mecanicien': nomMecanicien?.trim().isEmpty == true
          ? null
          : nomMecanicien?.trim(),
      'telephone': telephone.trim(),
      'adresse': adresse.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'specialites': specialites,
      'horaires': horaires,
      'est_disponible': estDisponible,
      // Étape 11 : le nouvel interrupteur manuel reprend la
      // disponibilité choisie à l'inscription, pour que les
      // deux colonnes soient cohérentes dès la création du
      // compte (le mode est 'manuel' par défaut).
      'disponible_manuel': estDisponible,
      'est_visible': true,
      'abonnement_actif': true,
      'note_moyenne': 0,
      'nombre_avis': 0,
      'statut_verification': 'en_attente',
      'position_confirmee': false,
    });
  }

  /// Retourne le profil mécanicien de l'utilisateur connecté.
  Future<Mecanicien?> obtenirMecanicienConnecte() async {
    final User? utilisateur = utilisateurConnecte;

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

  /// Déconnecte l'utilisateur.
  Future<void> deconnecter() async {
    await _auth.signOut();
  }
}
