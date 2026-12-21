import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Une question posée par l'assistant et la réponse du mécanicien.
class EchangeVerification {
  const EchangeVerification({
    required this.question,
    required this.reponse,
  });

  /// Question en français, telle qu'elle est envoyée à l'IA.
  final String question;

  /// Réponse tapée par le mécanicien.
  final String reponse;
}

/// Résultat de la discussion avec l'IA.
class VerdictDiscussion {
  const VerdictDiscussion({
    required this.verdict,
    required this.confiance,
    required this.resume,
    required this.motif,
  });

  /// 'vrai_mecanicien', 'doute' ou 'pas_mecanicien'.
  final String verdict;

  /// Confiance de l'IA, de 0 à 100.
  final int confiance;

  /// Une phrase qui explique le jugement.
  final String resume;

  /// Raison du refus, vide si le verdict est favorable.
  final String motif;
}

/// Résultat de l'analyse de la photo du garage.
class VerdictPhoto {
  const VerdictPhoto({
    required this.garageVisible,
    required this.confiance,
    required this.description,
  });

  /// Vrai si la photo montre un garage ou un atelier.
  final bool garageVisible;

  /// Confiance de l'IA, de 0 à 100.
  final int confiance;

  /// Une phrase qui décrit ce que montre la photo.
  final String description;
}

/// Résultat complet de la vérification, tel qu'enregistré.
class ResultatVerification {
  const ResultatVerification({
    required this.statut,
    required this.motif,
    required this.resume,
    required this.photoUrl,
  });

  /// 'verifie', 'a_verifier' ou 'refuse'.
  final String statut;

  /// Motif du refus, vide sinon.
  final String motif;

  /// Résumé pour l'administrateur.
  final String resume;

  /// Chemin de la photo dans le bucket 'photos-garages'.
  final String? photoUrl;
}

/// Erreur de vérification, avec un code que l'écran traduit.
class VerificationException implements Exception {
  const VerificationException(this.code, [this.detail = '']);

  /// 'cle_api_manquante', 'limite_atteinte',
  /// 'modele_indisponible', 'photo_trop_lourde',
  /// 'erreur_reseau', 'erreur_inattendue'.
  final String code;

  /// Détail technique, pour le message d'erreur.
  final String detail;

  @override
  String toString() => 'VerificationException($code): $detail';
}

/// Service de vérification des mécaniciens (étape 10).
///
/// Parcours en 3 étapes : informations, vérification par IA
/// (discussion + photo du garage), confirmation GPS au garage.
///
/// L'IA passe par OpenRouter, avec des modèles gratuits
/// (vérifiés en décembre 2026 sur les listes publiques de
/// modèles gratuits OpenRouter — ces listes changent souvent,
/// vérifiez openrouter.ai/models?max_price=0 avant de compiler) :
/// - discussion : nvidia/nemotron-3.5-lightning:free
///   (le même que le tuteur d'OGORA, rapide, 1M de contexte) ;
/// - photo : nvidia/nemotron-3.5-super-vl:free
///   (texte + image, 1M de contexte).
/// Si un modèle a disparu, le service essaie le modèle de
/// secours de la même liste, puis renvoie une erreur claire :
/// la photo est alors quand même enregistrée et le compte est
/// marqué 'a_verifier' pour que l'administrateur regarde.
///
/// Limites des modèles gratuits OpenRouter : 20 requêtes par
/// minute, 50 par jour (1 000 par jour après un achat unique
/// de 10 dollars de crédits — les appels gratuits ne
/// consomment pas ces crédits). Pour quelques inscriptions
/// par jour, 50 suffisent au lancement.
///
/// LA CLÉ API NE DOIT JAMAIS ÊTRE ÉCRITE EN DUR DANS LE CODE.
/// Elle est lue dans la variable d'environnement
/// OPENROUTER_API_KEY, passée au lancement ou à la compilation :
///   flutter run --dart-define=OPENROUTER_API_KEY=sk-or-...
///   flutter build apk --dart-define=OPENROUTER_API_KEY=sk-or-...
///   flutter build web --dart-define=OPENROUTER_API_KEY=sk-or-...
/// La clé se crée gratuitement sur openrouter.ai/keys.
/// En production, le plus sûr est de passer par une fonction
/// Supabase Edge Function qui garde la clé côté serveur : le
/// service accepte une adresse de base différente (baseUrl)
/// pour cela, sans changer les écrans.
class ServiceVerification {
  ServiceVerification({
    SupabaseClient? client,
    String? baseUrl,
    String? cleApi,
  })  : _client = client ?? Supabase.instance.client,
        _baseUrl = baseUrl ?? _adresseOpenRouter,
        _cleApi = cleApi ?? _cleApiEnvironnement;

  final SupabaseClient _client;

  /// Adresse de l'API (OpenRouter par défaut, ou une fonction
  /// Supabase Edge Function en production).
  final String _baseUrl;

  /// Clé API OpenRouter (vide si non fournie au lancement).
  final String _cleApi;

  static const String _adresseOpenRouter =
      'https://openrouter.ai/api/v1';

  /// Lue à la compilation avec --dart-define.
  static const String _cleApiEnvironnement =
      String.fromEnvironment('OPENROUTER_API_KEY', defaultValue: '');

  /// Modèle gratuit pour la discussion (vérifié en déc. 2026).
  static const String modeleDiscussion =
      'nvidia/nemotron-3.5-lightning:free';

  /// Modèles de secours pour la discussion, dans l'ordre.
  static const List<String> modelesDiscussionSecours =
      <String>['openrouter/free'];

  /// Modèle gratuit qui comprend les images (vérifié déc. 2026).
  static const String modelePhoto =
      'nvidia/nemotron-3.5-super-vl:free';

  /// Modèles de secours pour la photo, dans l'ordre.
  static const List<String> modelesPhotoSecours = <String>[
    'google/gemma-4-31b-it:free',
    'openrouter/free',
  ];

  /// Taille maximum d'une photo envoyée à l'IA : 8 Mo.
  static const int tailleMaxPhotoOctets = 8 * 1024 * 1024;

  /// Nom du bucket Storage pour les photos de garage.
  static const String bucketPhotos = 'photos-garages';

  /// Envoie la photo du garage dans le Storage et retourne
  /// son chemin (par exemple <id-utilisateur>/garage.jpg).
  Future<String> envoyerPhoto(XFile photo) async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      throw const VerificationException('erreur_inattendue');
    }

    final Uint8List octets = await photo.readAsBytes();

    if (octets.lengthInBytes > tailleMaxPhotoOctets) {
      throw const VerificationException('photo_trop_lourde');
    }

    final String typeMime = photo.mimeType ?? 'image/jpeg';
    final String nomFichier = 'garage.jpg';
    final String chemin = '${utilisateur.id}/$nomFichier';

    await _client.storage.from(bucketPhotos).uploadBinary(
          chemin,
          octets,
          fileOptions: FileOptions(
            contentType: typeMime,
            upsert: true,
          ),
        );

    return chemin;
  }

  /// Vérifie la discussion : envoie les questions et les
  /// réponses à l'IA et lit son verdict en JSON.
  Future<VerdictDiscussion> verifierDiscussion(
    List<EchangeVerification> echanges,
  ) async {
    _verifierCleApi();

    final StringBuffer conversation = StringBuffer();

    for (final EchangeVerification echange in echanges) {
      conversation.writeln('Question : ${echange.question}');
      conversation.writeln('Réponse : ${echange.reponse}');
      conversation.writeln();
    }

    final String texte = await _appelerModele(
      modeles: <String>[
        modeleDiscussion,
        ...modelesDiscussionSecours,
      ],
      messages: <Map<String, dynamic>>[
        <String, dynamic>{
          'role': 'system',
          'content': _consigneDiscussion,
        },
        <String, dynamic>{
          'role': 'user',
          'content': conversation.toString(),
        },
      ],
    );

    final Map<String, dynamic>? json = _extraireJson(texte);

    if (json == null) {
      throw const VerificationException('reponse_invalide');
    }

    final String verdict =
        json['verdict']?.toString() ?? 'doute';

    return VerdictDiscussion(
      verdict: verdict == 'vrai_mecanicien' ||
              verdict == 'doute' ||
              verdict == 'pas_mecanicien'
          ? verdict
          : 'doute',
      confiance: _lireEntier(json['confiance']),
      resume: json['resume']?.toString() ?? '',
      motif: json['motif']?.toString() ?? '',
    );
  }

  /// Vérifie la photo du garage : envoie l'image à l'IA et
  /// lit son verdict en JSON.
  ///
  /// Retourne null si aucun modèle d'images n'est disponible :
  /// la photo reste enregistrée et le compte est marqué
  /// 'a_verifier' pour l'administrateur.
  Future<VerdictPhoto?> verifierPhoto(
    Uint8List octets,
  ) async {
    _verifierCleApi();

    if (octets.lengthInBytes > tailleMaxPhotoOctets) {
      throw const VerificationException('photo_trop_lourde');
    }

    final String imageBase64 = base64Encode(octets);

    final String texte;

    try {
      texte = await _appelerModele(
        modeles: <String>[
          modelePhoto,
          ...modelesPhotoSecours,
        ],
        messages: <Map<String, dynamic>>[
          <String, dynamic>{
            'role': 'user',
            'content': <Map<String, dynamic>>[
              <String, dynamic>{
                'type': 'text',
                'text': _consignePhoto,
              },
              <String, dynamic>{
                'type': 'image_url',
                'image_url': <String, dynamic>{
                  'url':
                      'data:image/jpeg;base64,$imageBase64',
                },
              },
            ],
          },
        ],
      );
    } on VerificationException catch (erreur) {
      if (erreur.code == 'modele_indisponible' ||
          erreur.code == 'limite_atteinte') {
        return null;
      }

      rethrow;
    }

    final Map<String, dynamic>? json = _extraireJson(texte);

    if (json == null) {
      return null;
    }

    return VerdictPhoto(
      garageVisible: json['garage_visible'] as bool? ?? false,
      confiance: _lireEntier(json['confiance']),
      description: json['description']?.toString() ?? '',
    );
  }

  /// Fait tout le parcours IA : envoie la photo, analyse la
  /// discussion et la photo, combine les verdicts et
  /// enregistre le résultat. Retourne le statut obtenu.
  Future<ResultatVerification> verifierMecanicien({
    required List<EchangeVerification> echanges,
    required XFile photo,
  }) async {
    final String photoUrl = await envoyerPhoto(photo);

    final VerdictDiscussion discussion =
        await verifierDiscussion(echanges);

    VerdictPhoto? photoVerdict;

    try {
      final Uint8List octets = await photo.readAsBytes();
      photoVerdict = await verifierPhoto(octets);
    } on VerificationException {
      photoVerdict = null;
    }

    final String statut;
    final String motif;
    final String resume;

    if (discussion.verdict == 'pas_mecanicien' &&
        discussion.confiance >= 60) {
      statut = 'refuse';
      motif = discussion.motif.isNotEmpty
          ? discussion.motif
          : discussion.resume;
      resume = 'Discussion : ${discussion.resume}';
    } else if (discussion.verdict == 'vrai_mecanicien' &&
        photoVerdict != null &&
        photoVerdict.garageVisible &&
        photoVerdict.confiance >= 60) {
      statut = 'verifie';
      motif = '';
      resume = 'Discussion : ${discussion.resume} '
          'Photo : ${photoVerdict.description}';
    } else {
      statut = 'a_verifier';
      motif = '';
      resume = 'Discussion : ${discussion.resume} '
          'Photo : ${photoVerdict?.description ?? 'non analysée par l’IA, à regarder'}.';
    }

    await _enregistrerResultat(
      statut: statut,
      photoUrl: photoUrl,
      motif: motif.isEmpty ? null : motif,
      resume: resume,
    );

    return ResultatVerification(
      statut: statut,
      motif: motif,
      resume: resume,
      photoUrl: photoUrl,
    );
  }

  /// Marque le compte 'a_verifier' quand l'IA est
  /// indisponible (clé manquante, limite atteinte...) : la
  /// photo est quand même enregistrée et l'administrateur
  /// regardera le compte à la main.
  Future<ResultatVerification> marquerAVerifier({
    required XFile? photo,
    required String motif,
  }) async {
    String? photoUrl;

    if (photo != null) {
      photoUrl = await envoyerPhoto(photo);
    }

    await _enregistrerResultat(
      statut: 'a_verifier',
      photoUrl: photoUrl,
      motif: null,
      resume: motif,
    );

    return ResultatVerification(
      statut: 'a_verifier',
      motif: '',
      resume: motif,
      photoUrl: photoUrl,
    );
  }

  /// Enregistre le résultat avec la fonction SQL sécurisée
  /// (seul chemin autorisé pour modifier la vérification).
  Future<void> _enregistrerResultat({
    required String statut,
    required String? photoUrl,
    required String? motif,
    required String? resume,
  }) async {
    try {
      await _client.rpc(
        'enregistrer_verification_mecanicien',
        params: <String, dynamic>{
          'p_statut': statut,
          'p_photo_url': photoUrl,
          'p_motif': motif,
          'p_resume': resume,
        },
      );
    } catch (erreur) {
      throw VerificationException(
        'erreur_inattendue',
        '$erreur',
      );
    }
  }

  /// Appelle un modèle OpenRouter et retourne le texte de la
  /// réponse. Essaie les modèles de secours dans l'ordre si le
  /// premier ne répond pas (modèle retiré, indisponible...).
  Future<String> _appelerModele({
    required List<String> modeles,
    required List<Map<String, dynamic>> messages,
  }) async {
    VerificationException? derniereErreur;

    for (final String modele in modeles) {
      try {
        return await _appelerUnModele(
          modele: modele,
          messages: messages,
        );
      } on VerificationException catch (erreur) {
        // La limite gratuite et la clé manquante concernent
        // le compte, pas le modèle : inutile d'essayer un autre.
        if (erreur.code == 'limite_atteinte' ||
            erreur.code == 'cle_api_manquante') {
          rethrow;
        }

        derniereErreur = erreur;
      }
    }

    throw derniereErreur ??
        const VerificationException('modele_indisponible');
  }

  Future<String> _appelerUnModele({
    required String modele,
    required List<Map<String, dynamic>> messages,
  }) async {
    final http.Response reponse;

    try {
      reponse = await http
          .post(
            Uri.parse('$_baseUrl/chat/completions'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_cleApi',
              'HTTP-Referer': 'https://mecanobf.app',
              'X-Title': 'MecanoBF',
            },
            body: jsonEncode(
              <String, dynamic>{
                'model': modele,
                'messages': messages,
                'temperature': 0.2,
                'max_tokens': 600,
              },
            ),
          )
          .timeout(const Duration(seconds: 60));
    } catch (erreur) {
      throw VerificationException(
        'erreur_reseau',
        '$erreur',
      );
    }

    if (reponse.statusCode == 401 ||
        reponse.statusCode == 403) {
      throw const VerificationException('cle_api_manquante');
    }

    if (reponse.statusCode == 429) {
      throw const VerificationException('limite_atteinte');
    }

    if (reponse.statusCode == 404) {
      throw VerificationException(
        'modele_indisponible',
        modele,
      );
    }

    if (reponse.statusCode != 200) {
      throw VerificationException(
        'erreur_inattendue',
        'HTTP ${reponse.statusCode}',
      );
    }

    final Map<String, dynamic> corps =
        jsonDecode(reponse.body) as Map<String, dynamic>;

    final List<dynamic>? choix = corps['choices'] as List<dynamic>?;

    if (choix == null || choix.isEmpty) {
      throw const VerificationException('reponse_invalide');
    }

    final Map<String, dynamic> message =
        choix.first['message'] as Map<String, dynamic>;

    final String? texte = message['content']?.toString();

    if (texte == null || texte.trim().isEmpty) {
      throw const VerificationException('reponse_invalide');
    }

    return texte;
  }

  /// La clé API est obligatoire : sans elle, aucune
  /// vérification IA n'est possible.
  void _verifierCleApi() {
    if (_cleApi.isEmpty) {
      throw const VerificationException('cle_api_manquante');
    }
  }

  /// Extrait le premier objet JSON d'une réponse de l'IA
  /// (l'IA ajoute parfois du texte autour du JSON).
  Map<String, dynamic>? _extraireJson(String texte) {
    final int debut = texte.indexOf('{');
    final int fin = texte.lastIndexOf('}');

    if (debut < 0 || fin <= debut) {
      return null;
    }

    try {
      final dynamic decodage =
          jsonDecode(texte.substring(debut, fin + 1));

      if (decodage is Map<String, dynamic>) {
        return decodage;
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  int _lireEntier(dynamic valeur) {
    if (valeur is int) {
      return valeur.clamp(0, 100);
    }

    if (valeur is num) {
      return valeur.toInt().clamp(0, 100);
    }

    return 50;
  }

  /// Consigne envoyée à l'IA pour la discussion.
  static const String _consigneDiscussion =
      'Tu es l’assistant de vérification de MécanoBF, une '
      'application du Burkina Faso qui met en relation des '
      'clients avec des mécaniciens. Une personne vient de '
      's’inscrire comme mécanicien. Tu dois juger, à partir de '
      'ses réponses, si c’est vraiment un mécanicien ou '
      'quelqu’un qui invente. Un vrai mécanicien parle de '
      'réparations concrètes, d’outils précis, de pannes réelles '
      'avec des détails techniques. Quelqu’un qui invente donne '
      'des réponses vagues, générales ou incohérentes. Réponds '
      'UNIQUEMENT avec un objet JSON, sans texte autour : '
      '{"verdict": "vrai_mecanicien" ou "doute" ou '
      '"pas_mecanicien", "confiance": nombre de 0 à 100, '
      '"resume": "une phrase qui explique ton jugement", '
      '"motif": "en une phrase, la raison si ce n’est pas un '
      'vrai mécanicien, sinon une chaîne vide"}.';

  /// Consigne envoyée à l'IA pour la photo.
  static const String _consignePhoto =
      'Cette photo est censée montrer le garage ou l’atelier '
      'd’un mécanicien au Burkina Faso. Dis-moi si on y voit '
      'vraiment un garage ou un atelier de mécanique : des '
      'outils, des motos ou des voitures en réparation, un '
      'établi, une enseigne de garage. Une photo d’une maison, '
      'd’une rue vide, d’une personne seule ou d’un paysage '
      'n’est pas un garage. Réponds UNIQUEMENT avec un objet '
      'JSON, sans texte autour : {"garage_visible": true ou '
      'false, "confiance": nombre de 0 à 100, "description": '
      '"une phrase qui décrit ce que montre la photo"}.';
}
