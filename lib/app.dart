import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'donnees/modeles/profil.dart';
import 'donnees/services/service_authentification.dart';
import 'donnees/services/service_preferences.dart';
import 'ecrans/accueil/ecran_accueil.dart';
import 'ecrans/authentification/ecran_connexion.dart';
import 'localisation/service_langue.dart';
import 'configuration/theme_mecanobf.dart';
import 'localisation/traductions.dart';
import 'widgets/animations_mecanobf.dart';

// ============================================================
// MécanoBF — Système de design (étape 7)
// Direction : « L'appli ressemble à un bon atelier : rangée,
// solide, et on trouve la bonne clé tout de suite. »
// Le monde : l'atelier. Vert forêt profond comme une tôle
// peinte, blanc cassé comme le papier et la poussière claire,
// vert lime comme la lampe du mécanicien : le point qui guide.
// Le lime ne sert qu'à l'action principale et aux repères
// importants ; tout le reste reste calme et discipliné.
// ============================================================

/// Vert forêt : couleur principale, AppBar, titres, fonds sombres.
const Color _vertForet = CouleursMecanobf.vertForet;

/// Blanc cassé : fond principal de l'application.
const Color _blancCasse = CouleursMecanobf.blancCasse;

/// Vert lime : accent, réservé à l'action principale et aux
/// repères importants (boutons principaux, disponibilité).
const Color _vertLime = CouleursMecanobf.vertLime;

/// Encre : texte principal sur fond clair.
const Color _encre = CouleursMecanobf.encre;

/// Texte secondaire : gris-vert, pour les informations
/// complémentaires (distance, horaires, sous-titres).
const Color _texteSecondaire = CouleursMecanobf.texteSecondaire;

/// Bordure discrète des cartes et des champs.
const Color _bordure = CouleursMecanobf.bordure;

/// Rouge brique : erreurs et « fermé », teinté vers la palette
/// au lieu du rouge vif des composants par défaut.
const Color _rougeBrique = CouleursMecanobf.rougeBrique;

/// Point d'entrée de l'application MécanoBF.
///
/// La langue courante est fournie à toute l'application grâce à un
/// [ValueListenableBuilder] sur le service de langue : dès que
/// l'utilisateur change de langue, toute l'interface se reconstruit
/// dans la nouvelle langue.
class ApplicationMecanoBF extends StatelessWidget {
  const ApplicationMecanoBF({
    required this.configurationValide,
    super.key,
  });

  final bool configurationValide;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: ServiceLangue.instance.langueNotifier,
      builder: (
        BuildContext context,
        String langue,
        Widget? enfant,
      ) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: ServicePreferences.theme,
          builder: (context, mode, _) => MaterialApp(
          themeMode: mode,
          darkTheme: _themeSombre,
          title: 'MécanoBF',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: _blancCasse,
            colorScheme: const ColorScheme.light(
              primary: _vertForet,
              onPrimary: _blancCasse,
              secondary: _vertLime,
              onSecondary: _vertForet,
              surface: Colors.white,
              onSurface: _encre,
              error: _rougeBrique,
              onError: Colors.white,
              outline: _bordure,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: _vertForet,
              foregroundColor: _blancCasse,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: false,
              titleTextStyle: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _blancCasse,
              ),
              iconTheme: IconThemeData(color: _blancCasse),
            ),
            textTheme: const TextTheme(
              headlineMedium: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: _vertForet,
                height: 1.2,
              ),
              titleLarge: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _vertForet,
                height: 1.25,
              ),
              titleMedium: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _encre,
                height: 1.3,
              ),
              bodyLarge: TextStyle(
                fontSize: 16,
                color: _encre,
                height: 1.45,
              ),
              bodyMedium: TextStyle(
                fontSize: 15,
                color: _encre,
                height: 1.45,
              ),
              bodySmall: TextStyle(
                fontSize: 13,
                color: _texteSecondaire,
                height: 1.4,
              ),
              labelLarge: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _encre,
              ),
            ),
            // L'action principale est vert lime avec un texte vert
            // forêt : c'est le seul élément qui attire l'œil.
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: _vertLime,
                foregroundColor: _vertForet,
                disabledBackgroundColor:
                    _vertLime.withValues(alpha: 0.4),
                disabledForegroundColor:
                    _vertForet.withValues(alpha: 0.5),
                minimumSize: const Size(64, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: _vertForet,
                side: const BorderSide(
                  color: _vertForet,
                  width: 1.5,
                ),
                minimumSize: const Size(64, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: _vertForet,
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            inputDecorationTheme: const InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(12),
                ),
                borderSide: BorderSide(color: _bordure),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(12),
                ),
                borderSide: BorderSide(color: _bordure),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(12),
                ),
                borderSide: BorderSide(
                  color: _vertForet,
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(12),
                ),
                borderSide: BorderSide(color: _rougeBrique),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              labelStyle: TextStyle(color: _texteSecondaire),
              hintStyle: TextStyle(color: _texteSecondaire),
              floatingLabelStyle: TextStyle(color: _vertForet),
            ),
            cardTheme: const CardThemeData(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(16),
                ),
                side: BorderSide(color: Color(0xFFE8E5E2)),
              ),
              margin: EdgeInsets.zero,
            ),
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: <TargetPlatform, PageTransitionsBuilder>{
                TargetPlatform.android: TransitionFluideMecanobf(),
                TargetPlatform.iOS: TransitionFluideMecanobf(),
                TargetPlatform.linux: TransitionFluideMecanobf(),
                TargetPlatform.macOS: TransitionFluideMecanobf(),
                TargetPlatform.windows: TransitionFluideMecanobf(),
                TargetPlatform.fuchsia: TransitionFluideMecanobf(),
              },
            ),
            // WidgetStateTextStyle garantit un texte blanc cassé bien
            // lisible quand un filtre est sélectionné (fond vert forêt).
            chipTheme: ChipThemeData(
              backgroundColor: Colors.white,
              selectedColor: _vertForet,
              checkmarkColor: _blancCasse,
              labelStyle: WidgetStateTextStyle.resolveWith(
                (Set<WidgetState> etats) {
                  final bool selectionne =
                      etats.contains(WidgetState.selected);
                  return TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selectionne ? _blancCasse : _vertForet,
                  );
                },
              ),
              secondaryLabelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _blancCasse,
              ),
              side: const BorderSide(color: _bordure),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith(
                (Set<WidgetState> etats) {
                  if (etats.contains(WidgetState.selected)) {
                    return _vertForet;
                  }
                  return Colors.white;
                },
              ),
              trackColor: WidgetStateProperty.resolveWith(
                (Set<WidgetState> etats) {
                  if (etats.contains(WidgetState.selected)) {
                    return _vertLime;
                  }
                  return _bordure;
                },
              ),
            ),
            checkboxTheme: CheckboxThemeData(
              fillColor: WidgetStateProperty.resolveWith(
                (Set<WidgetState> etats) {
                  if (etats.contains(WidgetState.selected)) {
                    return _vertForet;
                  }
                  return Colors.white;
                },
              ),
              checkColor: const WidgetStatePropertyAll(
                _blancCasse,
              ),
              side: const BorderSide(color: _bordure, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            radioTheme: const RadioThemeData(
              fillColor: WidgetStatePropertyAll(_vertForet),
            ),
            floatingActionButtonTheme:
                const FloatingActionButtonThemeData(
              backgroundColor: _vertLime,
              foregroundColor: _vertForet,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(16),
                ),
              ),
              extendedTextStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _vertForet,
              ),
            ),
            snackBarTheme: const SnackBarThemeData(
              backgroundColor: _vertForet,
              contentTextStyle: TextStyle(
                color: _blancCasse,
                fontSize: 15,
              ),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(12),
                ),
              ),
            ),
            dividerTheme: const DividerThemeData(
              color: Color(0xFFE8E5E2),
              thickness: 1,
              space: 1,
            ),
            progressIndicatorTheme:
                const ProgressIndicatorThemeData(
              color: _vertForet,
            ),
            bottomSheetTheme: const BottomSheetThemeData(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(20),
                ),
              ),
              titleTextStyle: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _vertForet,
              ),
            ),
          ),
          home: EcranDemarrageAnimeMecanobf(
            child: configurationValide
                ? const EcranAuthentification()
                : const EcranConfigurationManquante(),
          ),
        ));
      },
    );
  }
}

/// Thème sombre : fond ardoise-forêt, accent lime, filtres lisibles
/// et transitions fluides partagées avec le mode clair.
final ThemeData _themeSombre = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: const ColorScheme.dark(
    primary: _vertLime,
    onPrimary: _vertForet,
    secondary: _vertLime,
    onSecondary: _vertForet,
    surface: Color(0xFF1E2A32),
    onSurface: Color(0xFFEDF1F3),
    outline: Color(0xFF4A5A64),
  ),
  scaffoldBackgroundColor: const Color(0xFF121B21),
  appBarTheme: const AppBarTheme(
    backgroundColor: _vertForet,
    foregroundColor: _blancCasse,
    elevation: 0,
    scrolledUnderElevation: 0,
  ),
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.android: TransitionFluideMecanobf(),
      TargetPlatform.iOS: TransitionFluideMecanobf(),
      TargetPlatform.linux: TransitionFluideMecanobf(),
      TargetPlatform.macOS: TransitionFluideMecanobf(),
      TargetPlatform.windows: TransitionFluideMecanobf(),
      TargetPlatform.fuchsia: TransitionFluideMecanobf(),
    },
  ),
  chipTheme: ChipThemeData(
    backgroundColor: const Color(0xFF1E2A32),
    selectedColor: _vertLime,
    checkmarkColor: _vertForet,
    labelStyle: WidgetStateTextStyle.resolveWith(
      (Set<WidgetState> etats) {
        final bool selectionne =
            etats.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: selectionne
              ? _vertForet
              : const Color(0xFFEDF1F3),
        );
      },
    ),
    secondaryLabelStyle: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: _vertForet,
    ),
    side: const BorderSide(color: Color(0xFF4A5A64)),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(20),
      ),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: _vertLime,
      foregroundColor: _vertForet,
      minimumSize: const Size(64, 52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      textStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: _vertLime,
      side: const BorderSide(color: _vertLime, width: 1.5),
      minimumSize: const Size(64, 52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      textStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  cardTheme: const CardThemeData(
    color: Color(0xFF1E2A32),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      side: BorderSide(color: Color(0xFF2E3D47)),
    ),
    margin: EdgeInsets.zero,
  ),
  bannerTheme: const MaterialBannerThemeData(
    backgroundColor: Color(0xFF1E2A32),
    elevation: 0,
  ),
);

class EcranAuthentification extends StatefulWidget {
  const EcranAuthentification({super.key});

  @override
  State<EcranAuthentification> createState() =>
      _EcranAuthentificationState();
}

class _EcranAuthentificationState
    extends State<EcranAuthentification> {
  late final ServiceAuthentification
      _serviceAuthentification;
  int _tentativeProfil = 0;

  @override
  void initState() {
    super.initState();
    _serviceAuthentification = ServiceAuthentification();
  }

  void _reessayerProfil() {
    setState(() {
      _tentativeProfil++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _serviceAuthentification
          .changementsAuthentification,
      builder: (
        BuildContext context,
        AsyncSnapshot<AuthState> instant,
      ) {
        final Session? session =
            _serviceAuthentification.sessionActuelle;

        if (instant.connectionState ==
                ConnectionState.waiting &&
            session == null) {
          return const _EcranChargement();
        }

        if (session == null) {
          return EcranConnexion(
            serviceAuthentification:
                _serviceAuthentification,
          );
        }

        return FutureBuilder<Profil?>(
          key: ValueKey<String>(
            '${session.user.id}_$_tentativeProfil',
          ),
          future: _serviceAuthentification
              .obtenirProfilConnecte(),
          builder: (
            BuildContext context,
            AsyncSnapshot<Profil?> resultat,
          ) {
            if (resultat.connectionState ==
                ConnectionState.waiting) {
              return const _EcranChargement();
            }

            if (resultat.hasError || resultat.data == null) {
              return _EcranErreurProfil(
                serviceAuthentification:
                    _serviceAuthentification,
                onReessayer: _reessayerProfil,
              );
            }

            final Profil profil = resultat.data!;

            // La langue du profil devient la langue de l'application.
            // Si le profil n'a pas de langue, le français est utilisé.
            ServiceLangue.instance.initialiserDepuisProfil(
              profil.langue,
            );

            return EcranAccueil(
              profil: profil,
              serviceAuthentification:
                  _serviceAuthentification,
            );
          },
        );
      },
    );
  }
}

class _EcranChargement extends StatelessWidget {
  const _EcranChargement();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class _EcranErreurProfil extends StatelessWidget {
  const _EcranErreurProfil({
    required this.serviceAuthentification,
    required this.onReessayer,
  });

  final ServiceAuthentification serviceAuthentification;
  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) {
    final String langue = ServiceLangue.instance.langue;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(
                Icons.wifi_off_outlined,
                size: 64,
                color: _rougeBrique,
              ),
              const SizedBox(height: 16),
              Text(
                Traductions.texte(langue, 'profil_introuvable'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onReessayer,
                  icon: const Icon(Icons.refresh),
                  label: Text(
                    Traductions.texte(langue, 'reessayer'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    serviceAuthentification.deconnecter();
                  },
                  child: Text(
                    Traductions.texte(langue, 'se_deconnecter'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EcranConfigurationManquante extends StatelessWidget {
  const EcranConfigurationManquante({super.key});

  @override
  Widget build(BuildContext context) {
    final String langue = ServiceLangue.instance.langue;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(
                Icons.settings,
                size: 64,
                color: _vertForet,
              ),
              const SizedBox(height: 20),
              Text(
                Traductions.texte(
                  langue,
                  'config_supabase_manquante',
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                Traductions.texte(
                  langue,
                  'config_supabase_aide',
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
