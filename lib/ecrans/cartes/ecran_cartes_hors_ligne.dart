import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/services/service_cartes_hors_ligne.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';

/// Écran des cartes hors-ligne, une par ville.
///
/// L'utilisateur y voit les villes du Burkina Faso, télécharge la
/// carte de sa ville (et d'autres villes s'il s'y rend souvent),
/// met à jour une carte déjà téléchargée ou la supprime pour
/// libérer de la place.
///
/// Si [villeADemarrer] est renseigné (nom d'une ville, par exemple
/// la ville choisie à l'inscription), le téléchargement de cette
/// ville démarre tout seul à l'ouverture de l'écran, si elle n'est
/// pas déjà téléchargée.
class EcranCartesHorsLigne extends StatefulWidget {
  const EcranCartesHorsLigne({
    this.villeADemarrer,
    super.key,
  });

  final String? villeADemarrer;

  @override
  State<EcranCartesHorsLigne> createState() =>
      _EcranCartesHorsLigneState();
}

class _EcranCartesHorsLigneState
    extends State<EcranCartesHorsLigne> {
  final ServiceCartesHorsLigne _service =
      ServiceCartesHorsLigne();

  List<EtatVille> _villes = <EtatVille>[];
  bool _chargement = true;
  bool _sansInternet = false;

  /// Code de la ville en cours de téléchargement (null si aucun).
  String? _villeEnCours;
  ProgressionTelechargement? _progression;

  StreamSubscription<ProgressionTelechargement>? _abonnement;
  bool _demarrageAutoFait = false;

  @override
  void initState() {
    super.initState();
    _chargerVilles();
  }

  @override
  void dispose() {
    _abonnement?.cancel();
    super.dispose();
  }

  /// Raccourci pour traduire une chaîne dans la langue courante.
  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  /// Comme [_t], avec des paramètres entre accolades.
  String _tp(String cle, Map<String, String> valeurs) {
    return Traductions.texteAvec(
      ServiceLangue.instance.langue,
      cle,
      valeurs,
    );
  }

  Future<void> _chargerVilles() async {
    setState(() {
      _chargement = true;
    });

    final bool enLigne = await _service.aInternet();
    final List<EtatVille> villes = await _service.listerVilles();

    if (!mounted) {
      return;
    }

    setState(() {
      _villes = villes;
      _sansInternet = !enLigne;
      _chargement = false;
    });

    // Démarrage automatique de la ville donnée à l'ouverture
    // (par exemple la ville choisie à l'inscription).
    if (!_demarrageAutoFait && widget.villeADemarrer != null) {
      _demarrageAutoFait = true;

      final VilleTelechargeable? ville =
          _service.villeParNom(widget.villeADemarrer!);

      if (ville != null) {
        final EtatVille etat = villes.firstWhere(
          (EtatVille element) => element.ville.code == ville.code,
        );

        if (!etat.telechargee || !etat.satelliteTelechargee) {
          _demarrerTelechargement(etat);
        }
      }
    }
  }

  void _afficherMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _demarrerTelechargement(
    EtatVille etat, {
    bool mettreAJour = false,
  }) async {
    // Un seul téléchargement à la fois : le serveur de tuiles
    // n'aime pas qu'on le bouscule.
    if (_villeEnCours != null) {
      return;
    }

    if (!await _service.aInternet()) {
      _afficherMessage(_t('pas_internet_telecharger'));
      return;
    }

    setState(() {
      _villeEnCours = etat.ville.code;
      _progression = null;
    });

    await _abonnement?.cancel();

    _abonnement = _service
        .telechargerVille(
      etat.ville,
      mettreAJour: mettreAJour,
    )
        .listen(
      (ProgressionTelechargement progres) {
        if (mounted) {
          setState(() {
            _progression = progres;
          });
        }
      },
      onError: (Object erreur) async {
        if (!mounted) {
          return;
        }

        setState(() {
          _villeEnCours = null;
          _progression = null;
        });

        _afficherMessage(
          _tp(
            'erreur_telechargement',
            <String, String>{'erreur': '$erreur'},
          ),
        );

        await _chargerVilles();
      },
      onDone: () async {
        if (!mounted) {
          return;
        }

        final String nomVille = etat.ville.nom;
        final bool etaitMiseAJour = mettreAJour;

        setState(() {
          _villeEnCours = null;
          _progression = null;
        });

        await _chargerVilles();

        if (!mounted) {
          return;
        }

        _afficherMessage(
          _tp(
            etaitMiseAJour
                ? 'ville_mise_a_jour'
                : 'ville_telechargee_succes',
            <String, String>{'ville': nomVille},
          ),
        );
      },
    );
  }

  Future<void> _annulerTelechargement(EtatVille etat) async {
    await _abonnement?.cancel();
    await _service.annulerTelechargement(etat.ville);

    if (!mounted) {
      return;
    }

    setState(() {
      _villeEnCours = null;
      _progression = null;
    });

    _afficherMessage(_t('telechargement_annule'));

    await _chargerVilles();
  }

  Future<void> _confirmerSuppression(EtatVille etat) async {
    final bool? confirmer = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            _tp(
              'confirmer_supprimer_carte',
              <String, String>{'ville': etat.ville.nom},
            ),
          ),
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
              child: Text(_t('supprimer')),
            ),
          ],
        );
      },
    );

    if (confirmer != true || !mounted) {
      return;
    }

    await _service.supprimerVille(etat.ville);
    await _chargerVilles();

    if (mounted) {
      _afficherMessage(
        _tp(
          'ville_supprimee',
          <String, String>{'ville': etat.ville.nom},
        ),
      );
    }
  }

  Future<void> _confirmerMiseAJour(EtatVille etat) async {
    final bool? confirmer = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            _tp(
              'confirmer_mettre_a_jour_carte',
              <String, String>{'ville': etat.ville.nom},
            ),
          ),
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
              child: Text(_t('mettre_a_jour')),
            ),
          ],
        );
      },
    );

    if (confirmer == true) {
      await _demarrerTelechargement(
        etat,
        mettreAJour: true,
      );
    }
  }

  String _texteTaille(EtatVille etat) {
    final String taille =
        _service.formaterTaille(etat.tailleKo);

    return _tp(
      'taille_telechargee',
      <String, String>{'taille': taille},
    );
  }

  String _texteTuiles(EtatVille etat) {
    return _tp(
      'nombre_tuiles',
      <String, String>{'nombre': '${etat.nombreTuiles}'},
    );
  }

  String _texteTailleSatellite(EtatVille etat) {
    final String taille =
        _service.formaterTaille(etat.tailleKoSatellite);

    return _tp(
      'taille_telechargee',
      <String, String>{'taille': taille},
    );
  }

  String _texteTuilesSatellite(EtatVille etat) {
    return _tp(
      'nombre_tuiles',
      <String, String>{
        'nombre': '${etat.nombreTuilesSatellite}',
      },
    );
  }

  Widget _construireCarteVille(EtatVille etat) {
    final bool enCours =
        _villeEnCours == etat.ville.code;
    final ProgressionTelechargement? progres =
        enCours ? _progression : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  backgroundColor: etat.telechargee
                      ? CouleursMecanobf.vertLime
                      : CouleursMecanobf.bordureLegere,
                  child: Icon(
                    etat.telechargee
                        ? Icons.map_outlined
                        : Icons.cloud_download_outlined,
                    color: etat.telechargee
                        ? CouleursMecanobf.vertForet
                        : CouleursMecanobf.texteSecondaire,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        etat.ville.nom,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        etat.telechargee
                            ? '${_t('carte_telechargee')} - '
                                '${_texteTaille(etat)} '
                                '(${_texteTuiles(etat)})'
                            : _t('carte_non_telechargee'),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        etat.satelliteTelechargee
                            ? '${_t('satellite_telecharge')} - '
                                '${_texteTailleSatellite(etat)} '
                                '(${_texteTuilesSatellite(etat)})'
                            : _t('satellite_non_telecharge'),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (enCours) ...<Widget>[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progres == null
                    ? null
                    : (progres.pourcentage / 100)
                        .clamp(0, 1),
                backgroundColor:
                    CouleursMecanobf.bordureLegere,
              ),
              const SizedBox(height: 6),
              Text(
                progres == null
                    ? _t('telechargement_en_cours')
                    : '${_t(progres.couche == 'satellite' ? 'telechargement_satellite' : 'telechargement_plan')} : '
                        '${progres.pourcentage.toStringAsFixed(0)} % - '
                        '${_tp(
                      'progression_telechargement',
                      <String, String>{
                        'actuel': '${progres.tuilesTentees}',
                        'total': '${progres.tuilesTotales}',
                      },
                    )}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  _annulerTelechargement(etat);
                },
                icon: const Icon(Icons.cancel_outlined),
                label: Text(_t('annuler')),
              ),
            ] else if (!etat.telechargee) ...<Widget>[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _villeEnCours != null
                    ? null
                    : () {
                        _demarrerTelechargement(etat);
                      },
                icon: const Icon(Icons.download),
                label: Text(_t('telecharger')),
              ),
            ] else ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _villeEnCours != null
                          ? null
                          : () {
                              _confirmerMiseAJour(etat);
                            },
                      icon: const Icon(Icons.refresh),
                      label: Text(_t('mettre_a_jour')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            CouleursMecanobf.rougeBrique,
                        side: const BorderSide(
                          color: CouleursMecanobf.rougeBrique,
                          width: 1.5,
                        ),
                      ),
                      onPressed: _villeEnCours != null
                          ? null
                          : () {
                              _confirmerSuppression(etat);
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: Text(_t('supprimer')),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Les cartes hors-ligne ne fonctionnent pas sur le web.
    if (kIsWeb) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_t('cartes_hors_ligne')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              _t('hors_ligne_non_disponible_web'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('cartes_hors_ligne')),
        actions: <Widget>[
          IconButton(
            tooltip: _t('actualiser'),
            onPressed:
                _chargement ? null : _chargerVilles,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _chargement
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  if (_sansInternet)
                    MaterialBanner(
                      backgroundColor: Colors.white,
                      elevation: 0,
                      content: Text(
                        _t('pas_internet_telecharger'),
                      ),
                      leading: const Icon(
                        Icons.wifi_off_outlined,
                        color: CouleursMecanobf.vertForet,
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _sansInternet = false;
                            });
                          },
                          child: Text(_t('fermer')),
                        ),
                      ],
                    ),
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: 12,
                    ),
                    child: Text(
                      _t('villes_burkina'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (_villes
                      .where(
                        (EtatVille etat) =>
                            etat.telechargee,
                      )
                      .isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child: Text(
                        _t('aucune_ville_telechargee'),
                        style:
                            Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ..._villes.map(_construireCarteVille),
                ],
              ),
      ),
    );
  }
}
