import 'package:supabase_flutter/supabase_flutter.dart';

import '../modeles/avis.dart';

/// Service de gestion des contacts et des avis.
class ServiceAvis {
  ServiceAvis({
    SupabaseClient? client,
  }) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Enregistre qu'un client a contacté un mécanicien.
  ///
  /// La ligne est créée ou mise à jour afin qu'un même client
  /// puisse contacter plusieurs fois le même mécanicien.
  Future<void> enregistrerContact({
    required String mecanicienId,
    required String canal,
  }) async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      throw const AuthException(
        'Vous devez être connecté pour contacter un mécanicien.',
      );
    }

    if (canal != 'telephone' && canal != 'whatsapp') {
      throw ArgumentError(
        'Le canal doit être telephone ou whatsapp.',
      );
    }

    await _client.from('contacts_mecaniciens').upsert(
      <String, dynamic>{
        'client_id': utilisateur.id,
        'mecanicien_id': mecanicienId,
        'canal': canal,
        'contacte_le': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'client_id,mecanicien_id',
    );
  }

  /// Vérifie si le client actuel peut publier un avis.
  Future<bool> peutLaisserAvis(String mecanicienId) async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      return false;
    }

    final dynamic resultat = await _client.rpc(
      'client_peut_laisser_avis',
      params: <String, dynamic>{
        'identifiant_mecanicien': mecanicienId,
      },
    );

    return resultat == true;
  }

  /// Récupère les avis d'un mécanicien.
  Future<List<Avis>> obtenirAvis(String mecanicienId) async {
    final List<dynamic> resultat = await _client
        .from('avis')
        .select()
        .eq('mecanicien_id', mecanicienId)
        .order('created_at', ascending: false);

    return resultat
        .whereType<Map>()
        .map(
          (Map valeur) => Avis.depuisMap(
            Map<String, dynamic>.from(valeur),
          ),
        )
        .toList();
  }

  /// Publie ou remplace l'avis du client actuel.
  Future<void> publierAvis({
    required String mecanicienId,
    required int note,
    String? commentaire,
  }) async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      throw const AuthException(
        'Vous devez être connecté pour publier un avis.',
      );
    }

    if (note < 1 || note > 5) {
      throw ArgumentError(
        'La note doit être comprise entre 1 et 5.',
      );
    }

    final String? commentaireNettoye =
        commentaire?.trim().isEmpty == true
            ? null
            : commentaire?.trim();

    await _client.from('avis').upsert(
      <String, dynamic>{
        'mecanicien_id': mecanicienId,
        'client_id': utilisateur.id,
        'note': note,
        'commentaire': commentaireNettoye,
      },
      onConflict: 'mecanicien_id,client_id',
    );
  }
}
