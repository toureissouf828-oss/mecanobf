import 'package:flutter/material.dart';

import '../../donnees/modeles/profil.dart';
import '../../donnees/services/service_authentification.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import '../mecaniciens/ecran_carte_mecaniciens.dart';
import '../mecaniciens/ecran_espace_mecanicien.dart';
import '../parametres/ecran_parametres.dart';

class EcranAccueil extends StatelessWidget {
  const EcranAccueil({
    required this.profil,
    required this.serviceAuthentification,
    super.key,
  });

  final Profil profil;
  final ServiceAuthentification serviceAuthentification;

  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  Future<void> _seDeconnecter(BuildContext context) async {
    final bool? confirmation = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(_t('deconnexion')),
          content: Text(_t('deconnexion_confirmation')),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: Text(_t('annuler')),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: Text(_t('deconnecter')),
            ),
          ],
        );
      },
    );

    if (confirmation == true) {
      await serviceAuthentification.deconnecter();
    }
  }

  Future<void> _ouvrirParametres(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const EcranParametres();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool estMecanicien =
        profil.typeCompte == TypeCompte.mecanicien;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          estMecanicien
              ? _t('espace_mecanicien')
              : 'MécanoBF',
        ),
        actions: <Widget>[
          IconButton(
            tooltip: _t('parametres'),
            onPressed: () {
              _ouvrirParametres(context);
            },
            icon: const Icon(Icons.settings),
          ),
          IconButton(
            tooltip: _t('se_deconnecter'),
            onPressed: () {
              _seDeconnecter(context);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: estMecanicien
          ? const EcranEspaceMecanicien()
          : EcranCarteMecaniciens(profil: profil),
    );
  }
}
