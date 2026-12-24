import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'configuration/configuration_supabase.dart';
import 'donnees/services/service_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise le stockage des cartes hors-ligne (tuiles
  // OpenStreetMap téléchargées par ville). Le paquet de cache ne
  // fonctionne pas sur le web : sur le web, on saute cette étape
  // et la carte reste en ligne, comme avant.
  //
  // Si l'initialisation échoue (téléphone sans espace, base
  // corrompue...), l'application continue quand même : les cartes
  // hors-ligne sont un confort, pas un blocage.
  if (!kIsWeb) {
    try {
      await FMTCObjectBoxBackend().initialise();
    } catch (_) {
      // On ignore l'erreur : l'application fonctionne sans
      // cartes hors-ligne, avec la carte en ligne.
    }
  }

  await ServicePreferences.charger();

  if (!ConfigurationSupabase.estConfiguree) {
    runApp(
      const ApplicationMecanoBF(
        configurationValide: false,
      ),
    );
    return;
  }

  await Supabase.initialize(
    url: ConfigurationSupabase.url,
    publishableKey: ConfigurationSupabase.clePublique,
  );

  runApp(
    const ApplicationMecanoBF(
      configurationValide: true,
    ),
  );
}
