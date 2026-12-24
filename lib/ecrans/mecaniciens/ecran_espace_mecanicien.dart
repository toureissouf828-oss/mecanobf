import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/abonnement.dart';
import '../../donnees/modeles/mecanicien.dart';
import '../../donnees/services/service_abonnements.dart';
import '../../donnees/services/service_geolocalisation.dart';
import '../../donnees/services/service_mecaniciens.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import '../abonnement/ecran_abonnement.dart';
import '../abonnement/ecran_validation_paiements.dart';
import '../inscription/ecran_confirmation_position.dart';
import '../inscription/ecran_verification_ia.dart';

class EcranEspaceMecanicien extends StatefulWidget {
  const EcranEspaceMecanicien({
    super.key,
  });

  @override
  State<EcranEspaceMecanicien> createState() =>
      _EcranEspaceMecanicienState();
}

class _EcranEspaceMecanicienState
    extends State<EcranEspaceMecanicien> {
  final ServiceMecaniciens _serviceMecaniciens =
      ServiceMecaniciens();
  final ServiceAbonnements _serviceAbonnements =
      ServiceAbonnements();

  Mecanicien? _mecanicien;
  Abonnement? _abonnement;
  bool _estAdmin = false;
  bool _chargement = true;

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
    _chargerProfil();
  }

  Future<void> _chargerProfil() async {
    setState(() {
      _chargement = true;
    });

    try {
      final Mecanicien? mecanicien =
          await _serviceMecaniciens
              .obtenirMecanicienConnecte();

      if (!mounted) {
        return;
      }

      setState(() {
        _mecanicien = mecanicien;
      });

      // L'abonnement et le rôle admin sont chargés à part : un
      // problème ici ne doit pas empêcher l'affichage de l'espace.
      try {
        final Abonnement? abonnement = await _serviceAbonnements
            .obtenirAbonnementConnecte();
        final bool estAdmin =
            await _serviceAbonnements.estAdministrateur();

        if (!mounted) {
          return;
        }

        setState(() {
          _abonnement = abonnement;
          _estAdmin = estAdmin;
        });
      } catch (_) {
        // L'écran reste utilisable sans la carte abonnement.
      }
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_charger_profil',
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

  Future<void> _modifierProfil() async {
    final Mecanicien? mecanicien = _mecanicien;

    if (mecanicien == null) {
      return;
    }

    final Mecanicien? resultat =
        await Navigator.of(context).push<Mecanicien>(
      MaterialPageRoute<Mecanicien>(
        builder: (BuildContext context) {
          return EcranModifierProfilMecanicien(
            mecanicien: mecanicien,
            serviceMecaniciens: _serviceMecaniciens,
          );
        },
      ),
    );

    if (resultat != null && mounted) {
      setState(() {
        _mecanicien = resultat;
      });
    }
  }

  /// Ouvre l'écran de mise à jour de la position GPS.
  ///
  /// La position est recapturée par le GPS du téléphone, quand le
  /// mécanicien est à son lieu de travail. Aucune saisie manuelle.
  Future<void> _mettreAJourPosition() async {
    final Mecanicien? mecanicien = _mecanicien;

    if (mecanicien == null) {
      return;
    }

    final Mecanicien? resultat =
        await Navigator.of(context).push<Mecanicien>(
      MaterialPageRoute<Mecanicien>(
        builder: (BuildContext context) {
          return EcranMettreAJourPosition(
            mecanicien: mecanicien,
            serviceMecaniciens: _serviceMecaniciens,
          );
        },
      ),
    );

    if (resultat != null && mounted) {
      setState(() {
        _mecanicien = resultat;
      });
    }
  }

  /// Continue la vérification IA (discussion + photo du garage).
  ///
  /// Utilisé quand le statut est 'en_attente' (parcours commencé
  /// mais abandonné à l'inscription) ou 'refuse' (le mécanicien
  /// peut refaire la vérification avec de meilleures réponses).
  Future<void> _continuerVerification() async {
    final bool termine =
        await Navigator.of(context).push<bool>(
              MaterialPageRoute<bool>(
                builder: (BuildContext context) {
                  return const EcranVerificationIA();
                },
              ),
            ) ??
            false;

    if (!mounted) {
      return;
    }

    await _chargerProfil();

    // Vérification terminée : on propose tout de suite la
    // confirmation de la position au garage.
    if (termine && mounted && _mecanicien != null) {
      await _confirmerPositionAuGarage();
    }
  }

  /// Confirme la position au garage : le mécanicien doit être
  /// sur place, avec le GPS et internet activés.
  ///
  /// Utilisé quand le statut est 'verifie' ou 'a_verifier' et
  /// que la position n'est pas encore confirmée.
  Future<void> _confirmerPositionAuGarage() async {
    final Mecanicien? mecanicien = _mecanicien;

    if (mecanicien == null) {
      return;
    }

    final Mecanicien? resultat =
        await Navigator.of(context).push<Mecanicien>(
      MaterialPageRoute<Mecanicien>(
        builder: (BuildContext context) {
          return EcranConfirmationPosition(
            mecanicien: mecanicien,
            serviceMecaniciens: _serviceMecaniciens,
          );
        },
      ),
    );

    if (resultat != null && mounted) {
      setState(() {
        _mecanicien = resultat;
      });
    }
  }

  Future<void> _ouvrirAbonnement() async {
    final Mecanicien? mecanicien = _mecanicien;

    if (mecanicien == null) {
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return EcranAbonnement(mecanicien: mecanicien);
        },
      ),
    );

    if (mounted) {
      await _chargerProfil();
    }
  }

  Future<void> _ouvrirValidation() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const EcranValidationPaiements();
        },
      ),
    );

    if (mounted) {
      await _chargerProfil();
    }
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _specialitesTexte(Mecanicien mecanicien) {
    return mecanicien.specialites.map(
      (String specialite) {
        return Traductions.texte(
          ServiceLangue.instance.langue,
          'specialite_$specialite',
        );
      },
    ).join(', ');
  }

  /// Carte de vérification (étape 10) : statut du compte et
  /// action à faire.
  ///
  /// - 'en_attente' : le mécanicien n'a pas terminé la
  ///   vérification. Bouton pour la continuer.
  /// - 'verifie' : le compte est vérifié. Si la position n'est
  ///   pas confirmée, bouton pour la confirmer au garage.
  /// - 'a_verifier' : l'administrateur doit encore regarder la
  ///   photo et les réponses. Si la position n'est pas
  ///   confirmée, bouton pour la confirmer au garage : le
  ///   garage deviendra visible dès que l'administrateur aura
  ///   validé.
  /// - 'refuse' : l'IA pense que ce n'est pas un mécanicien.
  ///   Le motif est affiché, avec un bouton pour refaire la
  ///   vérification.
  Widget _construireCarteVerification(Mecanicien mecanicien) {
    final String statut = mecanicien.statutVerification;

    final IconData icone;
    final Color couleur;
    final String titre;
    final String message;
    final String? bouton;
    final VoidCallback? actionBouton;

    switch (statut) {
      case 'verifie':
        icone = Icons.verified;
        couleur = CouleursMecanobf.vertForet;
        titre = _t('statut_verifie');
        message = mecanicien.positionConfirmee
            ? _t('verification_verifie_message_espace')
            : _t('verification_verifie_position_message');
        bouton = mecanicien.positionConfirmee
            ? null
            : _t('verification_continuer_position');
        actionBouton = mecanicien.positionConfirmee
            ? null
            : _confirmerPositionAuGarage;
      case 'a_verifier':
        icone = Icons.hourglass_top;
        couleur = CouleursMecanobf.ambre;
        titre = _t('statut_a_verifier');
        message = _t('verification_a_verifier_message_espace');
        bouton = mecanicien.positionConfirmee
            ? null
            : _t('verification_continuer_position');
        actionBouton = mecanicien.positionConfirmee
            ? null
            : _confirmerPositionAuGarage;
      case 'refuse':
        icone = Icons.cancel_outlined;
        couleur = CouleursMecanobf.rougeBrique;
        titre = _t('statut_refuse');
        message = mecanicien.motifRefus == null
            ? _t('verification_refuse_message_espace')
            : _tp(
                'motif_refus_label',
                <String, String>{
                  'motif': mecanicien.motifRefus!,
                },
              );
        bouton = _t('verification_refaire');
        actionBouton = _continuerVerification;
      case 'en_attente':
      default:
        icone = Icons.pending_outlined;
        couleur = CouleursMecanobf.ambre;
        titre = _t('statut_en_attente');
        message = _t('verification_en_attente_message');
        bouton = _t('verification_continuer');
        actionBouton = _continuerVerification;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icone, color: couleur),
                const SizedBox(width: 8),
                Text(
                  '${_t('statut_verification')} : $titre',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (bouton != null && actionBouton != null) ...<Widget>[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: actionBouton,
                child: Text(bouton),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Carte abonnement : statut et jours restants, avec un accès
  /// à l'écran « Mon abonnement ».
  Widget _construireCarteAbonnement() {
    final Abonnement? abonnement = _abonnement;

    if (abonnement == null) {
      return const SizedBox.shrink();
    }

    final String statut;
    final Color couleur;

    if (!abonnement.estActif) {
      statut = _t('statut_expire');
      couleur = CouleursMecanobf.rougeBrique;
    } else if (abonnement.estExpireBientot) {
      statut = _t('statut_expire_bientot');
      couleur = CouleursMecanobf.ambre;
    } else if (abonnement.statut == StatutAbonnement.essai) {
      statut = _t('statut_essai');
      couleur = CouleursMecanobf.vertForet;
    } else {
      statut = _t('statut_actif');
      couleur = CouleursMecanobf.vertForet;
    }

    final int joursRestants = abonnement.joursRestants;
    final String sousTitre = joursRestants == 1
        ? _t('jour_restant')
        : _tp(
            'jours_restants',
            <String, String>{'jours': '$joursRestants'},
          );

    return Card(
      child: ListTile(
        leading: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: couleur,
            shape: BoxShape.circle,
          ),
        ),
        title: Text(
          _t('mon_abonnement'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '$statut • $sousTitre',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _ouvrirAbonnement,
      ),
    );
  }

  /// Résumé du réglage de disponibilité, pour la carte de
  /// statut de l'accueil (lecture seule, étape 11).
  ///
  /// En mode automatique : les horaires et le prochain
  /// changement (« Ferme à 18:00 »). En mode manuel : juste
  /// le mot « Manuel ».
  String _resumeDisponibilite(Mecanicien mecanicien) {
    if (mecanicien.modeDisponibilite != 'auto') {
      return _t('disponibilite_manuel_texte');
    }

    final String horaires = _tp(
      'disponibilite_auto_horaires',
      <String, String>{
        'ouverture': mecanicien.heureOuverture,
        'fermeture': mecanicien.heureFermeture,
      },
    );

    final ProchainChangement? prochain =
        mecanicien.prochainChangement();

    if (prochain == null) {
      return horaires;
    }

    final String changement = prochain.devientDisponible
        ? _tp(
            'ouvre_a_heure',
            <String, String>{'heure': prochain.heure},
          )
        : _tp(
            'ferme_a_heure',
            <String, String>{'heure': prochain.heure},
          );

    return '$horaires • $changement';
  }

  /// Carte de statut de disponibilité (lecture seule).
  ///
  /// Depuis l'étape 11, il n'y a plus d'interrupteur rapide
  /// sur l'accueil du mécanicien : le réglage se fait
  /// uniquement dans ses paramètres. Cette carte montre le
  /// statut calculé en ce moment et le réglage choisi, avec
  /// un bouton « Modifier » qui ouvre les paramètres.
  Widget _construireCarteDisponibilite(
    Mecanicien mecanicien,
  ) {
    final bool disponible =
        mecanicien.estDisponibleMaintenant();

    return Card(
      child: ListTile(
        leading: Icon(
          disponible
              ? Icons.check_circle
              : Icons.pause_circle_outline,
          color: disponible
              ? CouleursMecanobf.vertForet
              : CouleursMecanobf.texteSecondaire,
        ),
        title: Text(
          '${_t('disponibilite')} : '
          '${disponible ? _t('disponible') : _t('pas_disponible')}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            _resumeDisponibilite(mecanicien),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        trailing: TextButton(
          onPressed: _modifierProfil,
          child: Text(_t('modifier_disponibilite')),
        ),
        onTap: _modifierProfil,
      ),
    );
  }

  Widget _construireInformation({
    required IconData icone,
    required String titre,
    required String contenu,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          icone,
          color: CouleursMecanobf.vertForet,
        ),
        title: Text(
          titre,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            contenu,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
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

    final Mecanicien? mecanicien = _mecanicien;

    if (mecanicien == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_t('espace_mecanicien')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              _t('profil_mecanicien_introuvable'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('espace_mecanicien')),
        actions: <Widget>[
          IconButton(
            tooltip: _t('modifier_profil'),
            onPressed: _modifierProfil,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _chargerProfil,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // En-tête vert forêt : le garage, aligné à gauche.
              Container(
                decoration: const BoxDecoration(
                  color: CouleursMecanobf.vertForet,
                  borderRadius: BorderRadius.all(
                    Radius.circular(20),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: CouleursMecanobf.vertLime,
                      child: Icon(
                        Icons.build,
                        size: 30,
                        color: CouleursMecanobf.vertForet,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            mecanicien.nomAffiche,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color:
                                  CouleursMecanobf.blancCasse,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _specialitesTexte(mecanicien),
                            style: TextStyle(
                              fontSize: 15,
                              color: CouleursMecanobf.blancCasse
                                  .withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _construireCarteVerification(mecanicien),
              const SizedBox(height: 16),
              _construireCarteDisponibilite(mecanicien),
              const SizedBox(height: 16),
              _construireCarteAbonnement(),
              if (_estAdmin) ...<Widget>[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _ouvrirValidation,
                  icon: const Icon(Icons.verified_outlined),
                  label: Text(_t('validation_paiements')),
                ),
              ],
              const SizedBox(height: 16),
              _construireInformation(
                icone: Icons.phone_outlined,
                titre: _t('telephone'),
                contenu: mecanicien.telephone,
              ),
              _construireInformation(
                icone: Icons.location_on_outlined,
                titre: _t('adresse'),
                contenu: mecanicien.adresse,
              ),
              _construireInformation(
                icone: Icons.category_outlined,
                titre: _t('specialites'),
                contenu: _specialitesTexte(mecanicien),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _modifierProfil,
                icon: const Icon(Icons.edit),
                label: Text(_t('modifier_mon_profil')),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _mettreAJourPosition,
                icon: const Icon(Icons.my_location),
                label: Text(_t('mettre_a_jour_position')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EcranModifierProfilMecanicien extends StatefulWidget {
  const EcranModifierProfilMecanicien({
    required this.mecanicien,
    required this.serviceMecaniciens,
    super.key,
  });

  final Mecanicien mecanicien;
  final ServiceMecaniciens serviceMecaniciens;

  @override
  State<EcranModifierProfilMecanicien> createState() =>
      _EcranModifierProfilMecanicienState();
}

class _EcranModifierProfilMecanicienState
    extends State<EcranModifierProfilMecanicien> {
  final GlobalKey<FormState> _cleFormulaire =
      GlobalKey<FormState>();

  late final TextEditingController _nomGarageController;
  late final TextEditingController _nomMecanicienController;
  late final TextEditingController _telephoneController;
  late final TextEditingController _adresseController;

  late String _modeDisponibilite;
  late String _heureOuverture;
  late String _heureFermeture;
  late bool _disponibleManuel;
  late Map<String, dynamic> _horaires;

  final Set<String> _specialites =
      <String>{};

  bool _enregistrement = false;

  static const List<String> _jours = <String>[
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche',
  ];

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

    final Mecanicien mecanicien = widget.mecanicien;

    _nomGarageController = TextEditingController(
      text: mecanicien.nomGarage,
    );
    _nomMecanicienController = TextEditingController(
      text: mecanicien.nomMecanicien,
    );
    _telephoneController = TextEditingController(
      text: mecanicien.telephone,
    );
    _adresseController = TextEditingController(
      text: mecanicien.adresse,
    );

    _modeDisponibilite = mecanicien.modeDisponibilite;
    _heureOuverture = mecanicien.heureOuverture;
    _heureFermeture = mecanicien.heureFermeture;
    _disponibleManuel = mecanicien.disponibleManuel;
    _specialites.addAll(mecanicien.specialites);
    _horaires = _copierHoraires(mecanicien.horaires);
  }

  @override
  void dispose() {
    _nomGarageController.dispose();
    _nomMecanicienController.dispose();
    _telephoneController.dispose();
    _adresseController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _copierHoraires(
    Map<String, dynamic> horaires,
  ) {
    final Map<String, dynamic> resultat =
        <String, dynamic>{};

    for (final String jour in _jours) {
      final dynamic horaire = horaires[jour];

      if (horaire is Map) {
        resultat[jour] = <String, String>{
          'ouverture':
              horaire['ouverture']?.toString() ?? '08:00',
          'fermeture':
              horaire['fermeture']?.toString() ?? '18:00',
        };
      } else {
        resultat[jour] = <String, String>{
          'ouverture': '08:00',
          'fermeture': '18:00',
        };
      }
    }

    return resultat;
  }

  Future<void> _modifierHeure({
    required String jour,
    required String type,
  }) async {
    final Map<String, dynamic> horaire =
        Map<String, dynamic>.from(
      _horaires[jour] as Map,
    );

    final String valeurActuelle =
        horaire[type]?.toString() ?? '08:00';

    final TimeOfDay heureInitiale =
        _convertirTimeOfDay(valeurActuelle);

    final TimeOfDay? nouvelleHeure =
        await showTimePicker(
      context: context,
      initialTime: heureInitiale,
      helpText: type == 'ouverture'
          ? _t('heure_ouverture')
          : _t('heure_fermeture'),
    );

    if (nouvelleHeure == null) {
      return;
    }

    horaire[type] = _formaterHeure(nouvelleHeure);

    setState(() {
      _horaires[jour] = horaire;
    });
  }

  /// Change l'heure d'ouverture ou de fermeture du mode
  /// automatique (étape 11), avec le sélecteur d'heure du
  /// téléphone.
  Future<void> _modifierHeureDisponibilite({
    required String type,
  }) async {
    final String valeurActuelle =
        type == 'ouverture' ? _heureOuverture : _heureFermeture;

    final TimeOfDay heureInitiale =
        _convertirTimeOfDay(valeurActuelle);

    final TimeOfDay? nouvelleHeure =
        await showTimePicker(
      context: context,
      initialTime: heureInitiale,
      helpText: type == 'ouverture'
          ? _t('heure_ouverture')
          : _t('heure_fermeture'),
    );

    if (nouvelleHeure == null) {
      return;
    }

    setState(() {
      if (type == 'ouverture') {
        _heureOuverture = _formaterHeure(nouvelleHeure);
      } else {
        _heureFermeture = _formaterHeure(nouvelleHeure);
      }
    });
  }

  TimeOfDay _convertirTimeOfDay(String valeur) {
    final List<String> parties = valeur.split(':');

    final int heures =
        int.tryParse(parties.first) ?? 8;
    final int minutes = parties.length > 1
        ? int.tryParse(parties[1]) ?? 0
        : 0;

    return TimeOfDay(
      hour: heures.clamp(0, 23),
      minute: minutes.clamp(0, 59),
    );
  }

  String _formaterHeure(TimeOfDay heure) {
    return '${heure.hour.toString().padLeft(2, '0')}:'
        '${heure.minute.toString().padLeft(2, '0')}';
  }

  String _jourAffiche(String jour) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      'jour_$jour',
    );
  }

  Future<void> _enregistrer() async {
    if (!_cleFormulaire.currentState!.validate()) {
      return;
    }

    if (_specialites.isEmpty) {
      _afficherMessage(
        _t('erreur_specialite_vide'),
      );
      return;
    }

    setState(() {
      _enregistrement = true;
    });

    try {
      // La disponibilité effective au moment de
      // l'enregistrement : elle garde la colonne
      // 'est_disponible' cohérente avec le nouveau réglage.
      final bool disponibleEffectif =
          Mecanicien.calculerDisponibilite(
        mode: _modeDisponibilite,
        ouverture: _heureOuverture,
        fermeture: _heureFermeture,
        manuel: _disponibleManuel,
      );

      final Mecanicien resultat =
          await widget.serviceMecaniciens.modifierProfil(
        nomGarage: _nomGarageController.text,
        nomMecanicien: _nomMecanicienController.text,
        telephone: _telephoneController.text,
        adresse: _adresseController.text,
        specialites: _specialites.toList(),
        horaires: _horaires,
        estDisponible: disponibleEffectif,
        modeDisponibilite: _modeDisponibilite,
        heureOuverture: _heureOuverture,
        heureFermeture: _heureFermeture,
        disponibleManuel: _disponibleManuel,
      );

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(resultat);
    } on PostgrestException catch (erreur) {
      _afficherMessage(erreur.message);
    } catch (erreur) {
      _afficherMessage(
        _tp(
          'erreur_enregistrer_modifications',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enregistrement = false;
        });
      }
    }
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _construireSpecialite({
    required String valeur,
    required String libelle,
  }) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(libelle),
      value: _specialites.contains(valeur),
      onChanged: (bool? selectionnee) {
        setState(() {
          if (selectionnee == true) {
            _specialites.add(valeur);
          } else {
            _specialites.remove(valeur);
          }
        });
      },
    );
  }

  Widget _construireHoraire(String jour) {
    final Map<String, dynamic> horaire =
        Map<String, dynamic>.from(
      _horaires[jour] as Map,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              _jourAffiche(jour),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _modifierHeure(
                        jour: jour,
                        type: 'ouverture',
                      );
                    },
                    child: Text(
                      '${_t('ouverture')}\n${horaire['ouverture']}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _modifierHeure(
                        jour: jour,
                        type: 'fermeture',
                      );
                    },
                    child: Text(
                      '${_t('fermeture')}\n${horaire['fermeture']}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('modifier_mon_profil')),
      ),
      body: SafeArea(
        child: Form(
          key: _cleFormulaire,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              TextFormField(
                controller: _nomGarageController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: _t('nom_garage'),
                  prefixIcon: const Icon(
                    Icons.store_outlined,
                    color: CouleursMecanobf.vertForet,
                  ),
                ),
                validator: (String? valeur) {
                  if (valeur == null ||
                      valeur.trim().length < 2) {
                    return _t('erreur_nom_garage');
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nomMecanicienController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: _t('nom_mecanicien'),
                  prefixIcon: const Icon(
                    Icons.person_outline,
                    color: CouleursMecanobf.vertForet,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _telephoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: _t('telephone'),
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: CouleursMecanobf.vertForet,
                  ),
                ),
                validator: (String? valeur) {
                  if (valeur == null ||
                      valeur.trim().length < 6) {
                    return _t('erreur_numero_invalide');
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _adresseController,
                maxLines: 2,
                textCapitalization:
                    TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: _t('adresse'),
                  prefixIcon: const Icon(
                    Icons.location_on_outlined,
                    color: CouleursMecanobf.vertForet,
                  ),
                ),
                validator: (String? valeur) {
                  if (valeur == null ||
                      valeur.trim().length < 3) {
                    return _t('erreur_adresse_invalide');
                  }

                  return null;
                },
              ),
              const SizedBox(height: 28),
              Text(
                _t('specialites'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              _construireSpecialite(
                valeur: 'moto',
                libelle: _t('specialite_moto'),
              ),
              _construireSpecialite(
                valeur: 'voiture',
                libelle: _t('specialite_voiture'),
              ),
              _construireSpecialite(
                valeur: 'camion',
                libelle: _t('specialite_camion'),
              ),
              _construireSpecialite(
                valeur: 'collage_chaud',
                libelle: _t('specialite_collage_chaud'),
              ),
              _construireSpecialite(
                valeur: 'lavage',
                libelle: _t('specialite_lavage'),
              ),
              const SizedBox(height: 12),
              Text(
                _t('disponibilite'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                _t('mode_disponibilite'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: Text(_t('mode_disponibilite_auto')),
                subtitle: Text(_t('mode_auto_aide')),
                value: 'auto',
                groupValue: _modeDisponibilite,
                onChanged: (String? valeur) {
                  if (valeur != null) {
                    setState(() {
                      _modeDisponibilite = valeur;
                    });
                  }
                },
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: Text(_t('mode_disponibilite_manuel')),
                subtitle: Text(_t('mode_manuel_aide')),
                value: 'manuel',
                groupValue: _modeDisponibilite,
                onChanged: (String? valeur) {
                  if (valeur != null) {
                    setState(() {
                      _modeDisponibilite = valeur;
                    });
                  }
                },
              ),
              if (_modeDisponibilite == 'auto') ...<Widget>[
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _modifierHeureDisponibilite(
                            type: 'ouverture',
                          );
                        },
                        child: Text(
                          '${_t('heure_ouverture')}\n'
                          '$_heureOuverture',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _modifierHeureDisponibilite(
                            type: 'fermeture',
                          );
                        },
                        child: Text(
                          '${_t('heure_fermeture')}\n'
                          '$_heureFermeture',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...<Widget>[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _t('je_suis_disponible'),
                    style:
                        Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    _disponibleManuel
                        ? _t('disponible_aide_oui')
                        : _t('disponible_aide_non'),
                    style:
                        Theme.of(context).textTheme.bodySmall,
                  ),
                  value: _disponibleManuel,
                  onChanged: (bool valeur) {
                    setState(() {
                      _disponibleManuel = valeur;
                    });
                  },
                ),
              ],
              const SizedBox(height: 20),
              Text(
                _t('horaires_ouverture'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ..._jours.map(_construireHoraire),
              const SizedBox(height: 16),
              FilledButton(
                onPressed:
                    _enregistrement ? null : _enregistrer,
                child: _enregistrement
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: CouleursMecanobf.vertForet,
                        ),
                      )
                    : Text(
                        _t('enregistrer_modifications'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Écran « Mettre à jour ma position ».
///
/// Le mécanicien doit être physiquement à son lieu de travail :
/// l'information le dit clairement, puis un bouton capture la
/// position avec le GPS du téléphone. La position s'affiche sur
/// une petite carte en lecture seule (marqueur fixe, impossible
/// à déplacer) avec les coordonnées et la précision. Le
/// mécanicien confirme, et la position est enregistrée.
/// Aucune saisie manuelle n'est autorisée : c'est un choix
/// volontaire pour éviter les erreurs et les fausses positions.
class EcranMettreAJourPosition extends StatefulWidget {
  const EcranMettreAJourPosition({
    required this.mecanicien,
    required this.serviceMecaniciens,
    super.key,
  });

  final Mecanicien mecanicien;
  final ServiceMecaniciens serviceMecaniciens;

  @override
  State<EcranMettreAJourPosition> createState() =>
      _EcranMettreAJourPositionState();
}

class _EcranMettreAJourPositionState
    extends State<EcranMettreAJourPosition> {
  PositionUtilisateur? _positionCapturee;
  bool _captureEnCours = false;
  bool _enregistrement = false;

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

  Future<void> _capturerPosition() async {
    setState(() {
      _captureEnCours = true;
    });

    try {
      final PositionUtilisateur position =
          await ServiceGeolocalisation()
              .obtenirPositionActuelle();

      if (!mounted) {
        return;
      }

      setState(() {
        _positionCapturee = position;
      });
    } on GeolocalisationException catch (erreur) {
      _afficherMessage(
        _messageGeolocalisation(erreur),
      );
    } catch (erreur) {
      _afficherMessage(
        _tp(
          'erreur_position_gps',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _captureEnCours = false;
        });
      }
    }
  }

  /// Traduit un message d'erreur de géolocalisation dans la
  /// langue de l'utilisateur.
  String _messageGeolocalisation(GeolocalisationException erreur) {
    if (erreur.message.contains('désactivée')) {
      return _t('erreur_gps_desactive');
    }

    if (erreur.message.contains('bloquée')) {
      return _t('erreur_gps_bloquee');
    }

    if (erreur.message.contains('refusée')) {
      return _t('erreur_gps_refusee');
    }

    return erreur.message;
  }

  Future<void> _confirmerPosition() async {
    final PositionUtilisateur? position = _positionCapturee;

    if (position == null) {
      return;
    }

    setState(() {
      _enregistrement = true;
    });

    try {
      final Mecanicien resultat =
          await widget.serviceMecaniciens.modifierPosition(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('position_mise_a_jour')),
          backgroundColor: CouleursMecanobf.vertForet,
        ),
      );

      Navigator.of(context).pop(resultat);
    } on PostgrestException catch (erreur) {
      _afficherMessage(erreur.message);
    } catch (erreur) {
      _afficherMessage(
        _tp(
          'erreur_enregistrer_position',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enregistrement = false;
        });
      }
    }
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Petite carte en lecture seule : le marqueur est fixe, on ne
  /// peut ni déplacer la carte ni déplacer le marqueur.
  Widget _construireMiniCartePosition(
    PositionUtilisateur position,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 220,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(
              position.latitude,
              position.longitude,
            ),
            initialZoom: 16,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'bf.mecanobf.app',
            ),
            MarkerLayer(
              markers: <Marker>[
                Marker(
                  point: LatLng(
                    position.latitude,
                    position.longitude,
                  ),
                  width: 50,
                  height: 50,
                  child: const Icon(
                    Icons.location_on,
                    size: 44,
                    color: CouleursMecanobf.vertForet,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final PositionUtilisateur? position = _positionCapturee;

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('mettre_a_jour_position')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Container(
              decoration: BoxDecoration(
                color: CouleursMecanobf.vertForet,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.location_on,
                    color: CouleursMecanobf.vertLime,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _t('position_gps_auto_titre'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: CouleursMecanobf.blancCasse,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _t('position_gps_auto_message'),
                          style: TextStyle(
                            fontSize: 14,
                            color: CouleursMecanobf.blancCasse
                                .withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _tp(
                'coordonnees',
                <String, String>{
                  'latitude': widget.mecanicien.latitude
                      .toStringAsFixed(6),
                  'longitude': widget.mecanicien.longitude
                      .toStringAsFixed(6),
                },
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (position == null)
              FilledButton.icon(
                onPressed:
                    _captureEnCours ? null : _capturerPosition,
                icon: _captureEnCours
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: CouleursMecanobf.vertForet,
                        ),
                      )
                    : const Icon(Icons.my_location),
                label: Text(
                  _captureEnCours
                      ? _t('capture_position_en_cours')
                      : _t('enregistrer_ma_position'),
                ),
              )
            else ...<Widget>[
              _construireMiniCartePosition(position),
              const SizedBox(height: 8),
              Text(
                _t('position_enregistree'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: CouleursMecanobf.vertForet,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _tp(
                  'coordonnees',
                  <String, String>{
                    'latitude':
                        position.latitude.toStringAsFixed(6),
                    'longitude':
                        position.longitude.toStringAsFixed(6),
                  },
                ),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                _tp(
                  'precision_gps',
                  <String, String>{
                    'metres': position.precisionMetres
                        .toStringAsFixed(0),
                  },
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed:
                    _captureEnCours ? null : _capturerPosition,
                icon: const Icon(Icons.refresh),
                label: Text(_t('reprendre_position')),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed:
                    _enregistrement ? null : _confirmerPosition,
                child: _enregistrement
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: CouleursMecanobf.vertForet,
                        ),
                      )
                    : Text(_t('confirmer_position')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
