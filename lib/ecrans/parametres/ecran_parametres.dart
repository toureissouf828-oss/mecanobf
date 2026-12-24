import 'package:flutter/material.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/services/service_preferences.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import 'ecran_choix_langue.dart';

/// Écran Paramètres de l'application.
///
/// Deux réglages : la langue et le thème (Clair, Sombre, Système).
/// Le thème est appliqué tout de suite et sauvegardé sur le
/// téléphone par [ServicePreferences].
class EcranParametres extends StatelessWidget {
  const EcranParametres({super.key});

  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  Future<void> _ouvrirChoixLangue(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const EcranChoixLangue();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('parametres')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Text(
              _t('langue'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: const BorderRadius.all(
                  Radius.circular(16),
                ),
                side: const BorderSide(
                  color: CouleursMecanobf.bordureLegere,
                  width: 1,
                ),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.language,
                  color: CouleursMecanobf.vertForet,
                ),
                title: Text(_t('choisir_langue')),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: CouleursMecanobf.texteSecondaire,
                ),
                onTap: () {
                  _ouvrirChoixLangue(context);
                },
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _t('theme'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: ServicePreferences.theme,
              builder: (
                BuildContext context,
                ThemeMode mode,
                _,
              ) {
                return Column(
                  children: <Widget>[
                    _OptionTheme(
                      mode: ThemeMode.light,
                      titre: _t('theme_clair'),
                      icone: Icons.light_mode,
                      selectionne: mode == ThemeMode.light,
                    ),
                    const SizedBox(height: 8),
                    _OptionTheme(
                      mode: ThemeMode.dark,
                      titre: _t('theme_sombre'),
                      icone: Icons.dark_mode,
                      selectionne: mode == ThemeMode.dark,
                    ),
                    const SizedBox(height: 8),
                    _OptionTheme(
                      mode: ThemeMode.system,
                      titre: _t('theme_systeme'),
                      icone: Icons.settings_brightness,
                      selectionne: mode == ThemeMode.system,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTheme extends StatelessWidget {
  const _OptionTheme({
    required this.mode,
    required this.titre,
    required this.icone,
    required this.selectionne,
  });

  final ThemeMode mode;
  final String titre;
  final IconData icone;
  final bool selectionne;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(
          Radius.circular(16),
        ),
        side: BorderSide(
          color: selectionne
              ? CouleursMecanobf.vertForet
              : CouleursMecanobf.bordureLegere,
          width: selectionne ? 2 : 1,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: selectionne
              ? CouleursMecanobf.vertLime
              : CouleursMecanobf.bordureLegere,
          child: Icon(
            icone,
            color: selectionne
                ? CouleursMecanobf.vertForet
                : CouleursMecanobf.texteSecondaire,
          ),
        ),
        title: Text(
          titre,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        trailing: selectionne
            ? const Icon(
                Icons.check_circle,
                color: CouleursMecanobf.vertForet,
              )
            : const Icon(
                Icons.circle_outlined,
                color: CouleursMecanobf.texteSecondaire,
              ),
        onTap: () {
          ServicePreferences.definirTheme(mode);
        },
      ),
    );
  }
}
