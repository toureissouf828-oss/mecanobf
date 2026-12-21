import 'package:supabase_flutter/supabase_flutter.dart';

import '../modeles/abonnement.dart';
import '../modeles/paiement_abonnement.dart';

/// Service des abonnements et des paiements Mobile Money.
///
/// Règles (étape 8) :
/// - essai gratuit de 2 mois à l'inscription (créé par la base) ;
/// - ensuite, abonnement mensuel payant par Mobile Money ;
/// - le mécanicien envoie sa demande de renouvellement (montant,
///   numéro Mobile Money, opérateur, référence de la transaction) ;
/// - l'administrateur valide ou refuse. La validation prolonge
///   l'abonnement d'un mois.
/// Pas d'intégration automatique à l'API Orange Money dans cette
/// étape : elle demandera un compte marchand.
class ServiceAbonnements {
  ServiceAbonnements({
    SupabaseClient? client,
  }) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Vrai si l'utilisateur connecté est l'administrateur.
  Future<bool> estAdministrateur() async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      return false;
    }

    final Map<String, dynamic>? resultat = await _client
        .from('profils')
        .select('est_admin')
        .eq('id', utilisateur.id)
        .maybeSingle();

    if (resultat == null) {
      return false;
    }

    return resultat['est_admin'] as bool? ?? false;
  }

  /// Marque comme expirés les abonnements dont la date de fin est
  /// passée. Appelé à l'ouverture des écrans d'abonnement : aucune
  /// tâche planifiée n'est nécessaire.
  Future<int> rafraichirExpiration() async {
    try {
      final dynamic resultat = await _client.rpc(
        'rafraichir_abonnements_expires',
      );

      if (resultat is int) {
        return resultat;
      }

      return 0;
    } catch (_) {
      return 0;
    }
  }

  /// Dernier abonnement d'un mécanicien (le plus récent).
  Future<Abonnement?> obtenirAbonnementCourant({
    required String mecanicienId,
  }) async {
    final Map<String, dynamic>? resultat = await _client
        .from('abonnements')
        .select()
        .eq('mecanicien_id', mecanicienId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (resultat == null) {
      return null;
    }

    return Abonnement.depuisMap(resultat);
  }

  /// Abonnement du mécanicien connecté.
  Future<Abonnement?> obtenirAbonnementConnecte() async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      return null;
    }

    return obtenirAbonnementCourant(
      mecanicienId: utilisateur.id,
    );
  }

  /// Envoie une demande de renouvellement : le mécanicien a payé
  /// par Mobile Money, il donne son numéro, l'opérateur et la
  /// référence de la transaction. Le paiement reste « en attente »
  /// jusqu'à la validation de l'administrateur.
  Future<PaiementAbonnement> demanderRenouvellement({
    required String mecanicienId,
    required String? abonnementId,
    required int montantFcfa,
    required String numeroMobileMoney,
    required String operateur,
    required String referenceTransaction,
  }) async {
    final User? utilisateur = _client.auth.currentUser;

    if (utilisateur == null) {
      throw const AuthException(
        'Vous devez être connecté.',
      );
    }

    if (montantFcfa <= 0) {
      throw const PostgrestException(
        message: 'Montant invalide.',
      );
    }

    if (numeroMobileMoney.trim().length < 8) {
      throw const PostgrestException(
        message: 'Saisissez un numéro Mobile Money valide.',
      );
    }

    if (referenceTransaction.trim().length < 3) {
      throw const PostgrestException(
        message: 'Saisissez la référence de la transaction.',
      );
    }

    final Map<String, dynamic> resultat = await _client
        .from('paiements_abonnement')
        .insert(<String, dynamic>{
          'mecanicien_id': mecanicienId,
          'abonnement_id': abonnementId,
          'montant_fcfa': montantFcfa,
          'numero_mobile_money': numeroMobileMoney.trim(),
          'operateur': operateur,
          'reference_transaction':
              referenceTransaction.trim(),
          'statut': 'en_attente',
        })
        .select()
        .single();

    return PaiementAbonnement.depuisMap(resultat);
  }

  /// Historique des paiements d'un mécanicien, du plus récent au
  /// plus ancien.
  Future<List<PaiementAbonnement>> listerPaiements({
    required String mecanicienId,
  }) async {
    final List<dynamic> resultat = await _client
        .from('paiements_abonnement')
        .select()
        .eq('mecanicien_id', mecanicienId)
        .order('created_at', ascending: false);

    return resultat
        .whereType<Map>()
        .map(
          (Map valeur) => PaiementAbonnement.depuisMap(
            Map<String, dynamic>.from(valeur),
          ),
        )
        .toList();
  }

  /// Paiements en attente de validation (administrateur
  /// seulement), du plus ancien au plus récent.
  Future<List<PaiementAbonnement>>
      listerPaiementsEnAttente() async {
    final List<dynamic> resultat = await _client
        .from('paiements_abonnement')
        .select('*, mecaniciens(nom_garage, nom_mecanicien)')
        .eq('statut', 'en_attente')
        .order('created_at', ascending: true);

    return resultat
        .whereType<Map>()
        .map(
          (Map valeur) => PaiementAbonnement.depuisMap(
            Map<String, dynamic>.from(valeur),
          ),
        )
        .toList();
  }

  /// Valide un paiement et prolonge l'abonnement d'un mois
  /// (administrateur seulement, vérifié dans la base).
  Future<void> validerPaiement({
    required String paiementId,
  }) async {
    await _client.rpc(
      'valider_paiement_abonnement',
      params: <String, dynamic>{
        'paiement_id': paiementId,
      },
    );
  }

  /// Refuse un paiement (administrateur seulement, vérifié dans
  /// la base). L'abonnement n'est pas prolongé.
  Future<void> refuserPaiement({
    required String paiementId,
  }) async {
    await _client.rpc(
      'refuser_paiement_abonnement',
      params: <String, dynamic>{
        'paiement_id': paiementId,
      },
    );
  }
}
