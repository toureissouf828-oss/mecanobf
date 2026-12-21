import 'package:flutter/material.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';

/// Écran de choix de la langue de l'application.
///
/// Trois choix : Français, Dioula (Julakan), Mooré (Mòoré).
/// Le choix est enregistré par [ServiceLangue] : il change tout de
/// suite sur le téléphone et il est sauvegardé dans le profil
/// Supabase quand l'utilisateur est connecté.
class EcranChoixLangue extends StatelessWidget {
  const EcranChoixLangue({super.key});

  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  Future<void> _choisir(BuildContext context, String code) async {
    final bool sauvegardeOk =
        await ServiceLangue.instance.changerLangue(code);

    if (!context.mounted) {
      return;
    }

    if (!sauvegardeOk) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('erreur_sauvegarde_langue')),
        ),
      );
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final String langueCourante = ServiceLangue.instance.langue;

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('choisir_langue')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _OptionLangue(
              code: 'fr',
              titre: 'Français',
              sousTitre: 'Français',
              selectionnee: langueCourante == 'fr',
              onChoisir: () {
                _choisir(context, 'fr');
              },
            ),
            const SizedBox(height: 8),
            _OptionLangue(
              code: 'dyu',
              titre: 'Dioula',
              sousTitre: 'Julakan',
              selectionnee: langueCourante == 'dyu',
              onChoisir: () {
                _choisir(context, 'dyu');
              },
            ),
            const SizedBox(height: 8),
            _OptionLangue(
              code: 'mos',
              titre: 'Mooré',
              sousTitre: 'Mòoré',
              selectionnee: langueCourante == 'mos',
              onChoisir: () {
                _choisir(context, 'mos');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionLangue extends StatelessWidget {
  const _OptionLangue({
    required this.code,
    required this.titre,
    required this.sousTitre,
    required this.selectionnee,
    required this.onChoisir,
  });

  final String code;
  final String titre;
  final String sousTitre;
  final bool selectionnee;
  final VoidCallback onChoisir;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(
          Radius.circular(16),
        ),
        side: BorderSide(
          color: selectionnee
              ? CouleursMecanobf.vertForet
              : CouleursMecanobf.bordureLegere,
          width: selectionnee ? 2 : 1,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: selectionnee
              ? CouleursMecanobf.vertLime
              : CouleursMecanobf.bordureLegere,
          child: Text(
            titre.characters.first,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selectionnee
                  ? CouleursMecanobf.vertForet
                  : CouleursMecanobf.texteSecondaire,
            ),
          ),
        ),
        title: Text(
          titre,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(
          sousTitre,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: selectionnee
            ? const Icon(
                Icons.check_circle,
                color: CouleursMecanobf.vertForet,
              )
            : const Icon(
                Icons.circle_outlined,
                color: CouleursMecanobf.texteSecondaire,
              ),
        onTap: onChoisir,
      ),
    );
  }
}
