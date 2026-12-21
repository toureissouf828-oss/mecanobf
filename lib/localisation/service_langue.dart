import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../configuration/constantes.dart';

/// Service de gestion de la langue de l'application.
///
/// La langue courante est exposée par un [ValueNotifier] pour que
/// toute l'interface se mette à jour dès qu'elle change.
/// La langue est lue depuis le profil (colonne `langue` de la table
/// `profils`) et sauvegardée dans Supabase quand l'utilisateur la
/// change depuis l'écran de choix de la langue.
///
/// Utilisation :
/// ```dart
/// // Lire la langue courante.
/// final String langue = ServiceLangue.instance.langue;
///
/// // Écouter les changements (dans app.dart).
/// ValueListenableBuilder<String>(
///   valueListenable: ServiceLangue.instance.langueNotifier,
///   builder: (context, langue, enfant) => ...,
/// );
/// ```
class ServiceLangue {
  ServiceLangue._();

  /// Instance unique utilisée par toute l'application.
  static final ServiceLangue instance = ServiceLangue._();

  /// Langue courante : 'fr', 'dyu' ou 'mos'.
  ///
  /// La valeur par défaut est le français.
  final ValueNotifier<String> langueNotifier =
      ValueNotifier<String>(ConstantesApplication.francais);

  /// Langue courante.
  String get langue => langueNotifier.value;

  /// Définit la langue localement, sans sauvegarder dans Supabase.
  ///
  /// Sert avant la connexion (écran de connexion, formulaire
  /// d'inscription) : il n'y a pas encore de profil à mettre à jour.
  void definirLangueLocale(String codeLangue) {
    langueNotifier.value = _normaliser(codeLangue);
  }

  /// Initialise la langue depuis le profil chargé après connexion.
  ///
  /// Appelée par app.dart quand le profil de l'utilisateur est connu.
  /// Ne sauvegarde rien : la valeur vient déjà de la base.
  void initialiserDepuisProfil(String? codeLangue) {
    langueNotifier.value = _normaliser(codeLangue);
  }

  /// Change la langue et la sauvegarde dans le profil Supabase.
  ///
  /// La langue change tout de suite sur le téléphone. Si un
  /// utilisateur est connecté, le nouveau choix est enregistré dans
  /// la colonne `langue` de sa ligne `profils`. Si personne n'est
  /// connecté, la langue est seulement changée localement.
  ///
  /// Retourne `true` si tout s'est bien passé, `false` si la
  /// sauvegarde dans Supabase a échoué (la langue locale reste
  /// changée dans ce cas, l'utilisateur peut réessayer plus tard).
  Future<bool> changerLangue(String codeLangue) async {
    final String code = _normaliser(codeLangue);

    langueNotifier.value = code;

    try {
      final User? utilisateur =
          Supabase.instance.client.auth.currentUser;

      if (utilisateur == null) {
        return true;
      }

      await Supabase.instance.client
          .from('profils')
          .update(<String, dynamic>{'langue': code})
          .eq('id', utilisateur.id);

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Ramène un code de langue à 'fr', 'dyu' ou 'mos'.
  ///
  /// Tout code inconnu (ou nul) retombe sur le français.
  String _normaliser(String? codeLangue) {
    if (codeLangue == null) {
      return ConstantesApplication.francais;
    }

    if (ConstantesApplication.languesDisponibles.contains(
      codeLangue,
    )) {
      return codeLangue;
    }

    return ConstantesApplication.francais;
  }
}
