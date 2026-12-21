import 'package:flutter/material.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/paiement_abonnement.dart';
import '../../donnees/services/service_abonnements.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';

/// Écran de validation des paiements (étape 8, administrateur
/// seulement).
///
/// Liste les paiements Mobile Money en attente (mécanicien,
/// montant, numéro, opérateur, référence, date) avec les boutons
/// Valider / Refuser. La validation prolonge l'abonnement d'un
/// mois ; le refus ne change rien à l'abonnement.
class EcranValidationPaiements extends StatefulWidget {
  const EcranValidationPaiements({
    super.key,
  });

  @override
  State<EcranValidationPaiements> createState() =>
      _EcranValidationPaiementsState();
}

class _EcranValidationPaiementsState
    extends State<EcranValidationPaiements> {
  final ServiceAbonnements _serviceAbonnements =
      ServiceAbonnements();

  List<PaiementAbonnement> _paiements = <PaiementAbonnement>[];
  bool _chargement = true;
  bool _estAdmin = false;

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

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
    });

    try {
      final bool estAdmin =
          await _serviceAbonnements.estAdministrateur();

      List<PaiementAbonnement> paiements =
          <PaiementAbonnement>[];

      if (estAdmin) {
        await _serviceAbonnements.rafraichirExpiration();

        paiements = await _serviceAbonnements
            .listerPaiementsEnAttente();
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _estAdmin = estAdmin;
        _paiements = paiements;
      });
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_charger_paiements',
            <String, String>{'erreur': '$erreur'},
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _chargement = false;
        });
      }
    }
  }

  Future<void> _valider(PaiementAbonnement paiement) async {
    final bool confirmer = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(_t('valider')),
              content: Text(
                _tp(
                  'confirmer_valider_paiement',
                  <String, String>{
                    'montant': '${paiement.montantFcfa}',
                  },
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
                  child: Text(_t('valider')),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmer) {
      return;
    }

    try {
      await _serviceAbonnements.validerPaiement(
        paiementId: paiement.id,
      );

      if (!mounted) {
        return;
      }

      _afficherMessage(_t('paiement_valide_succes'));
      await _charger();
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_valider_paiement',
            <String, String>{'erreur': '$erreur'},
          ),
        );
      }
    }
  }

  Future<void> _refuser(PaiementAbonnement paiement) async {
    final bool confirmer = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(_t('refuser')),
              content: Text(
                _t('confirmer_refuser_paiement'),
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
                  child: Text(_t('refuser')),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmer) {
      return;
    }

    try {
      await _serviceAbonnements.refuserPaiement(
        paiementId: paiement.id,
      );

      if (!mounted) {
        return;
      }

      _afficherMessage(_t('paiement_refuse_succes'));
      await _charger();
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_valider_paiement',
            <String, String>{'erreur': '$erreur'},
          ),
        );
      }
    }
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Date au format jour/mois/année, sans dépendance externe.
  String _formaterDate(DateTime date) {
    final String jour = date.day.toString().padLeft(2, '0');
    final String mois = date.month.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_estAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_t('validation_paiements')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              _t('acces_admin_seulement'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('validation_paiements')),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _charger,
          child: _paiements.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          _t('aucun_paiement_en_attente'),
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium,
                        ),
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    for (final PaiementAbonnement paiement
                        in _paiements)
                      Card(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                paiement.nomGarage ??
                                    paiement.mecanicienId,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _tp(
                                  'montant_fcfa',
                                  <String, String>{
                                    'montant':
                                        '${paiement.montantFcfa}',
                                  },
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      CouleursMecanobf.vertForet,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${paiement.operateur} • '
                                '${paiement.numeroMobileMoney}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_t('reference_transaction')} : '
                                '${paiement.referenceTransaction}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _tp(
                                  'paye_le',
                                  <String, String>{
                                    'date': _formaterDate(
                                      paiement.createdAt,
                                    ),
                                  },
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: () {
                                        _valider(paiement);
                                      },
                                      child:
                                          Text(_t('valider')),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        _refuser(paiement);
                                      },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            CouleursMecanobf
                                                .rougeBrique,
                                        side: const BorderSide(
                                          color:
                                              CouleursMecanobf
                                                  .rougeBrique,
                                        ),
                                      ),
                                      child:
                                          Text(_t('refuser')),
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
