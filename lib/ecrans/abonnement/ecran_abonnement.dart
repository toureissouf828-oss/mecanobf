import 'package:flutter/material.dart';

import '../../configuration/constantes.dart';
import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/abonnement.dart';
import '../../donnees/modeles/mecanicien.dart';
import '../../donnees/modeles/paiement_abonnement.dart';
import '../../donnees/services/service_abonnements.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';

/// Écran « Mon abonnement » du mécanicien (étape 8).
///
/// Affiche le plan, le statut (essai gratuit / actif / expire
/// bientôt / expiré), la date de fin et les jours restants, le prix
/// mensuel selon les spécialités du mécanicien, le formulaire de
/// renouvellement par Mobile Money et l'historique des paiements.
class EcranAbonnement extends StatefulWidget {
  const EcranAbonnement({
    required this.mecanicien,
    super.key,
  });

  final Mecanicien mecanicien;

  @override
  State<EcranAbonnement> createState() => _EcranAbonnementState();
}

class _EcranAbonnementState extends State<EcranAbonnement> {
  final ServiceAbonnements _serviceAbonnements =
      ServiceAbonnements();

  final GlobalKey<FormState> _cleFormulaire =
      GlobalKey<FormState>();

  final TextEditingController _numeroController =
      TextEditingController();
  final TextEditingController _referenceController =
      TextEditingController();

  Abonnement? _abonnement;
  List<PaiementAbonnement> _paiements = <PaiementAbonnement>[];
  bool _chargement = true;
  bool _formulaireVisible = false;
  bool _envoiEnCours = false;
  String _operateur = 'Orange Money';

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

  /// Prix mensuel selon les spécialités du mécanicien : celui de
  /// sa spécialité la plus chère (camion 6 500, voiture 4 500,
  /// moto 2 000, collage à chaud 1 750, lavage 450 FCFA).
  int get _prixMensuel {
    return ConstantesApplication.prixMensuelPourSpecialites(
      widget.mecanicien.specialites,
    );
  }

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _numeroController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
    });

    try {
      await _serviceAbonnements.rafraichirExpiration();

      final Abonnement? abonnement = await _serviceAbonnements
          .obtenirAbonnementCourant(
        mecanicienId: widget.mecanicien.id,
      );

      final List<PaiementAbonnement> paiements =
          await _serviceAbonnements.listerPaiements(
        mecanicienId: widget.mecanicien.id,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _abonnement = abonnement;
        _paiements = paiements;
      });
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_charger_abonnement',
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

  Future<void> _envoyerDemande() async {
    if (!(_cleFormulaire.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _envoiEnCours = true;
    });

    try {
      await _serviceAbonnements.demanderRenouvellement(
        mecanicienId: widget.mecanicien.id,
        abonnementId: _abonnement?.id,
        montantFcfa: _prixMensuel,
        numeroMobileMoney: _numeroController.text,
        operateur: _operateur,
        referenceTransaction: _referenceController.text,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _formulaireVisible = false;
        _numeroController.clear();
        _referenceController.clear();
      });

      _afficherMessage(_t('demande_paiement_envoyee'));
      await _charger();
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_envoyer_paiement',
            <String, String>{'erreur': '$erreur'},
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _envoiEnCours = false;
        });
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

  String _statutTexte(Abonnement abonnement) {
    if (!abonnement.estActif) {
      return _t('statut_expire');
    }

    if (abonnement.estExpireBientot) {
      return _t('statut_expire_bientot');
    }

    if (abonnement.statut == StatutAbonnement.essai) {
      return _t('statut_essai');
    }

    return _t('statut_actif');
  }

  Color _statutCouleur(Abonnement abonnement) {
    if (!abonnement.estActif) {
      return CouleursMecanobf.rougeBrique;
    }

    if (abonnement.estExpireBientot) {
      return CouleursMecanobf.ambre;
    }

    return CouleursMecanobf.vertForet;
  }

  String _paiementStatutTexte(PaiementAbonnement paiement) {
    switch (paiement.statut) {
      case StatutPaiement.valide:
        return _t('paiement_valide');
      case StatutPaiement.refuse:
        return _t('paiement_refuse');
      case StatutPaiement.enAttente:
        return _t('paiement_en_attente');
    }
  }

  Color _paiementStatutCouleur(PaiementAbonnement paiement) {
    switch (paiement.statut) {
      case StatutPaiement.valide:
        return CouleursMecanobf.vertForet;
      case StatutPaiement.refuse:
        return CouleursMecanobf.rougeBrique;
      case StatutPaiement.enAttente:
        return CouleursMecanobf.ambre;
    }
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

    final Abonnement? abonnement = _abonnement;

    if (abonnement == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_t('mon_abonnement')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              _t('abonnement_non_trouve'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }

    final int joursRestants = abonnement.joursRestants;

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('mon_abonnement')),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _charger,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // Panneau vert forêt : le statut, aligné à gauche.
              Container(
                decoration: const BoxDecoration(
                  color: CouleursMecanobf.vertForet,
                  borderRadius: BorderRadius.all(
                    Radius.circular(20),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _statutCouleur(abonnement),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: CouleursMecanobf.blancCasse,
                              width: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _statutTexte(abonnement),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: CouleursMecanobf.blancCasse,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _t('plan_mensuel'),
                      style: TextStyle(
                        fontSize: 15,
                        color: CouleursMecanobf.blancCasse
                            .withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _tp(
                        'prix_mensuel',
                        <String, String>{
                          'prix': '$_prixMensuel',
                        },
                      ),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: CouleursMecanobf.vertLime,
                      ),
                    ),
                    if (abonnement.dateFin != null) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        _tp(
                          'date_fin_abonnement',
                          <String, String>{
                            'date':
                                _formaterDate(abonnement.dateFin!),
                          },
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          color: CouleursMecanobf.blancCasse
                              .withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        joursRestants == 1
                            ? _t('jour_restant')
                            : _tp(
                                'jours_restants',
                                <String, String>{
                                  'jours': '$joursRestants',
                                },
                              ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: CouleursMecanobf.blancCasse,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (!abonnement.estActif)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _t('abonnement_expire_message'),
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(
                            color: CouleursMecanobf.rougeBrique,
                          ),
                    ),
                  ),
                ),
              if (abonnement.estExpireBientot)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _tp(
                        'abonnement_expire_bientot_message',
                        <String, String>{
                          'jours': '$joursRestants',
                        },
                      ),
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(
                            color: CouleursMecanobf.ambre,
                          ),
                    ),
                  ),
                ),
              if (!abonnement.estActif ||
                  abonnement.estExpireBientot)
                const SizedBox(height: 16),
              if (!_formulaireVisible)
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _formulaireVisible = true;
                    });
                  },
                  icon: const Icon(Icons.refresh),
                  label: Text(_t('renouveler')),
                ),
              if (_formulaireVisible) ...<Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _cleFormulaire,
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _t('renouveler_abonnement'),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            initialValue: _tp(
                              'montant_fcfa',
                              <String, String>{
                                'montant': '$_prixMensuel',
                              },
                            ),
                            readOnly: true,
                            decoration: InputDecoration(
                              labelText: _t('montant_a_payer'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: _operateur,
                            decoration: InputDecoration(
                              labelText:
                                  _t('operateur_mobile_money'),
                            ),
                            items: const <DropdownMenuItem<String>>[
                              DropdownMenuItem<String>(
                                value: 'Orange Money',
                                child: Text('Orange Money'),
                              ),
                              DropdownMenuItem<String>(
                                value: 'Moov Money',
                                child: Text('Moov Money'),
                              ),
                            ],
                            onChanged: (String? valeur) {
                              if (valeur != null) {
                                setState(() {
                                  _operateur = valeur;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _numeroController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText:
                                  _t('numero_mobile_money'),
                              helperText:
                                  _t('numero_mobile_money_aide'),
                            ),
                            validator: (String? valeur) {
                              if (valeur == null ||
                                  valeur.trim().length < 8) {
                                return _t(
                                  'erreur_numero_invalide',
                                );
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _referenceController,
                            decoration: InputDecoration(
                              labelText:
                                  _t('reference_transaction'),
                              helperText: _t(
                                'reference_transaction_aide',
                              ),
                            ),
                            validator: (String? valeur) {
                              if (valeur == null ||
                                  valeur.trim().length < 3) {
                                return _t(
                                  'erreur_reference_vide',
                                );
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: FilledButton(
                                  onPressed: _envoiEnCours
                                      ? null
                                      : _envoyerDemande,
                                  child: Text(
                                    _t('envoyer_demande_paiement'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              TextButton(
                                onPressed: _envoiEnCours
                                    ? null
                                    : () {
                                        setState(() {
                                          _formulaireVisible =
                                              false;
                                        });
                                      },
                                child: Text(_t('annuler')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                _t('historique_paiements'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (_paiements.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _t('aucun_paiement'),
                      style:
                          Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
              for (final PaiementAbonnement paiement in _paiements)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      _tp(
                        'montant_fcfa',
                        <String, String>{
                          'montant':
                              '${paiement.montantFcfa}',
                        },
                      ),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium,
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${paiement.operateur} • '
                        '${paiement.referenceTransaction}\n'
                        '${_tp(
                          'paye_le',
                          <String, String>{
                            'date': _formaterDate(
                              paiement.createdAt,
                            ),
                          },
                        )}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                    ),
                    trailing: Text(
                      _paiementStatutTexte(paiement),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color:
                            _paiementStatutCouleur(paiement),
                      ),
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
