import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../modeles/mecanicien.dart';

/// Mécaniciens gardés dans le téléphone, avec la date de la
/// dernière mise à jour (quand ils ont été chargés avec internet).
class DonneesMecaniciensEnCache {
  const DonneesMecaniciensEnCache({
    required this.mecaniciens,
    required this.dateSauvegarde,
  });

  final List<Mecanicien> mecaniciens;
  final DateTime dateSauvegarde;
}

/// Garde la liste des mécaniciens dans le téléphone pour pouvoir
/// l'afficher sans internet.
///
/// Le cache n'est mis à jour que quand la liste est chargée sans
/// recherche ni filtre, pour ne pas garder une liste incomplète.
/// Sans internet, la carte et la liste affichent les mécaniciens
/// gardés, avec la date de leur dernière mise à jour. L'appel et
/// WhatsApp restent possibles : ils n'ont pas besoin d'internet
/// dans l'application. Dès qu'internet revient, la liste est
/// rechargée et le cache est mis à jour.
class ServiceCacheMecaniciens {
  /// Liste des mécaniciens au format JSON.
  static const String _cleListe = 'mecaniciens_cache_json';

  /// Date de la dernière mise à jour du cache, au format ISO 8601.
  static const String _cleDate = 'mecaniciens_cache_date';

  /// Enregistre la liste des mécaniciens et la date du jour.
  Future<void> sauvegarder(List<Mecanicien> mecaniciens) async {
    final SharedPreferences prefs =
        await SharedPreferences.getInstance();

    final String json = jsonEncode(
      mecaniciens
          .map((Mecanicien mecanicien) => mecanicien.versMap())
          .toList(),
    );

    await prefs.setString(_cleListe, json);
    await prefs.setString(
      _cleDate,
      DateTime.now().toIso8601String(),
    );
  }

  /// Retourne les mécaniciens gardés, ou null s'il n'y en a aucun.
  ///
  /// Un cache abîmé (JSON illisible) retourne null au lieu de
  /// faire planter l'application.
  Future<DonneesMecaniciensEnCache?> charger() async {
    final SharedPreferences prefs =
        await SharedPreferences.getInstance();

    final String? json = prefs.getString(_cleListe);

    if (json == null) {
      return null;
    }

    try {
      final dynamic decodage = jsonDecode(json);

      if (decodage is! List) {
        return null;
      }

      final List<Mecanicien> mecaniciens = decodage
          .whereType<Map>()
          .map(
            (Map valeur) => Mecanicien.depuisMap(
              Map<String, dynamic>.from(valeur),
            ),
          )
          .toList();

      final String? dateTexte = prefs.getString(_cleDate);
      final DateTime date = DateTime.tryParse(dateTexte ?? '') ??
          DateTime.now();

      return DonneesMecaniciensEnCache(
        mecaniciens: mecaniciens,
        dateSauvegarde: date,
      );
    } catch (_) {
      return null;
    }
  }

  /// Efface les mécaniciens gardés et leur date.
  Future<void> vider() async {
    final SharedPreferences prefs =
        await SharedPreferences.getInstance();

    await prefs.remove(_cleListe);
    await prefs.remove(_cleDate);
  }
}
