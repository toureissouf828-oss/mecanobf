import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/mecanicien.dart';
import '../../donnees/modeles/profil.dart';
import '../../donnees/services/service_authentification.dart';
import '../../donnees/services/service_geolocalisation.dart';
import '../../donnees/services/service_mecaniciens.dart';
import '../../donnees/services/service_preferences.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import '../../widgets/animations_mecanobf.dart';
import '../cartes/ecran_cartes_hors_ligne.dart';
import '../inscription/ecran_confirmation_position.dart';
import '../inscription/ecran_verification_ia.dart';

class EcranInscription extends StatefulWidget {
  const EcranInscription({
    required this.serviceAuthentification,
    super.key,
  });

  final ServiceAuthentification serviceAuthentification;

  @override
  State<EcranInscription> createState() => _EcranInscriptionState();
}

class _EcranInscriptionState extends State<EcranInscription> {
  final GlobalKey<FormState> _cleFormulaire = GlobalKey<FormState>();

  final TextEditingController _nomCompletController =
      TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telephoneController =
      TextEditingController();
  final TextEditingController _villeController = TextEditingController();

  final TextEditingController _motDePasseController =
      TextEditingController();
  final TextEditingController _confirmationMotDePasseController =
      TextEditingController();

  final TextEditingController _nomGarageController =
      TextEditingController();
  final TextEditingController _nomMecanicienController =
      TextEditingController();
  final TextEditingController _adresseController =
      TextEditingController();

  TypeCompte _typeCompte = TypeCompte.client;
  String _langueChoisie = 'fr';
  bool _motDePasseVisible = false;
  bool _confirmationVisible = false;
  bool _estDisponible = false;
  bool _chargement = false;

  final Set<String> _specialitesSelectionnees = <String>{};

  TimeOfDay _heureOuverture = const TimeOfDay(
    hour: 8,
    minute: 0,
  );

  TimeOfDay _heureFermeture = const TimeOfDay(
    hour: 18,
    minute: 0,
  );

  /// Style des choix segmentés : le segment choisi est vert forêt,
  /// les autres restent blancs avec une bordure discrète.
  static final ButtonStyle _styleSegmentation =
      SegmentedButton.styleFrom(
    selectedBackgroundColor: CouleursMecanobf.vertForet,
    selectedForegroundColor: CouleursMecanobf.blancCasse,
    backgroundColor: Colors.white,
    foregroundColor: CouleursMecanobf.vertForet,
    side: const BorderSide(color: CouleursMecanobf.bordure),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
  );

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

  PositionUtilisateur? _position;

  @override
  void initState() {
    super.initState();
    _reprendreAtelier();
  }

  Future<void> _reprendreAtelier() async {
    final a = await ServicePreferences.atelierEnAttente();
    if (a == null || !mounted) {
      return;
    }
    setState(() {
      _typeCompte = TypeCompte.mecanicien;
      _nomGarageController.text = a['nom'] as String;
      _adresseController.text = a['adresse'] as String;
      _telephoneController.text = a['telephone'] as String;
      _specialitesSelectionnees
          .addAll((a['specialites'] as List).cast<String>());
      _position = PositionUtilisateur(
        latitude: a['latitude'] as double,
        longitude: a['longitude'] as double,
        precisionMetres: 0,
      );
    });
  }

  /// Le GPS fonctionne sans internet.
  Future<void> _capturerAtelier() async {
    try {
      final p = await ServiceGeolocalisation().obtenirPositionActuelle();
      if (mounted) {
        setState(() => _position = p);
      }
    } catch (erreur) {
      _afficherErreur('$erreur');
    }
  }

  Future<void> _garderHorsLigne() async {
    final p = _position;
    if (_typeCompte != TypeCompte.mecanicien || p == null) {
      _afficherErreur(
        'Pas de réseau. Mécanicien : enregistrez d’abord la position '
        'de votre atelier.',
      );
      return;
    }
    await ServicePreferences.garderAtelier(<String, dynamic>{
      'nom': _nomGarageController.text.trim(),
      'adresse': _adresseController.text.trim(),
      'telephone': _telephoneController.text.trim(),
      'specialites': _specialitesSelectionnees.toList(),
      'latitude': p.latitude,
      'longitude': p.longitude,
    });
    _afficherErreur(
      'Pas de réseau : atelier gardé sur ce téléphone. Revenez ici avec '
      'internet pour créer le compte.',
    );
  }

  @override
  void dispose() {
    _nomCompletController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _villeController.dispose();
    _motDePasseController.dispose();
    _confirmationMotDePasseController.dispose();
    _nomGarageController.dispose();
    _nomMecanicienController.dispose();
    _adresseController.dispose();
    super.dispose();
  }

  Future<void> _choisirHeureOuverture() async {
    final TimeOfDay? heure = await showTimePicker(
      context: context,
      initialTime: _heureOuverture,
      helpText: _t('heure_ouverture'),
    );

    if (heure != null) {
      setState(() {
        _heureOuverture = heure;
      });
    }
  }

  Future<void> _choisirHeureFermeture() async {
    final TimeOfDay? heure = await showTimePicker(
      context: context,
      initialTime: _heureFermeture,
      helpText: _t('heure_fermeture'),
    );

    if (heure != null) {
      setState(() {
        _heureFermeture = heure;
      });
    }
  }

  String _formaterHeure(TimeOfDay heure) {
    final String heures = heure.hour.toString().padLeft(2, '0');
    final String minutes = heure.minute.toString().padLeft(2, '0');

    return '$heures:$minutes';
  }

  Map<String, dynamic> _construireHoraires() {
    const List<String> jours = <String>[
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche',
    ];

    return <String, dynamic>{
      for (final String jour in jours)
        jour: <String, String>{
          'ouverture': _formaterHeure(_heureOuverture),
          'fermeture': _formaterHeure(_heureFermeture),
        },
    };
  }

  /// Change la langue du formulaire et de l'application.
  ///
  /// La langue est appliquée tout de suite pour que le formulaire
  /// s'affiche dans la langue choisie, et elle est envoyée à
  /// l'inscription pour être enregistrée dans le profil.
  void _choisirLangue(String codeLangue) {
    setState(() {
      _langueChoisie = codeLangue;
    });

    ServiceLangue.instance.definirLangueLocale(codeLangue);
  }

  /// Étapes 2 et 3 du parcours mécanicien (étape 10).
  ///
  /// Après la création du compte (étape 1, les informations),
  /// le mécanicien passe la vérification par IA (discussion +
  /// photo du garage), puis confirme sa position au garage.
  /// S'il abandonne ou si la vérification est refusée, son
  /// compte existe mais reste invisible : il pourra refaire la
  /// vérification plus tard depuis son espace.
  Future<void> _lancerParcoursVerification() async {
    final bool verifie =
        await Navigator.of(context).push<bool>(
              MaterialPageRoute<bool>(
                builder: (BuildContext context) {
                  return const EcranVerificationIA();
                },
              ),
            ) ??
            false;

    if (!mounted || !verifie) {
      return;
    }

    final Mecanicien? mecanicien =
        await ServiceMecaniciens().obtenirMecanicienConnecte();

    if (mecanicien == null || !mounted) {
      return;
    }

    await Navigator.of(context).push<Mecanicien>(
      MaterialPageRoute<Mecanicien>(
        builder: (BuildContext context) {
          return EcranConfirmationPosition(
            mecanicien: mecanicien,
            serviceMecaniciens: ServiceMecaniciens(),
          );
        },
      ),
    );
  }

  Future<void> _sInscrire() async {
    if (!_cleFormulaire.currentState!.validate()) {
      return;
    }

    if (_typeCompte == TypeCompte.mecanicien &&
        _specialitesSelectionnees.isEmpty) {
      _afficherErreur(
        _t('erreur_specialite_vide'),
      );
      return;
    }

    setState(() {
      _chargement = true;
    });

    try {
      // Étape 10 : un mécanicien ne donne plus sa position à
      // l'inscription. Elle sera confirmée plus tard, au garage
      // (étape 3 du parcours), avec le GPS et internet activés.
      // Le compte est créé sans position : il est invisible
      // pour les clients tant qu'il n'est pas vérifié et que
      // sa position n'est pas confirmée.
      await widget.serviceAuthentification.inscrire(
        email: _emailController.text,
        motDePasse: _motDePasseController.text,
        nomComplet: _nomCompletController.text,
        telephone: _telephoneController.text,
        typeCompte: _typeCompte,
        langue: _langueChoisie,
        villePrincipale: _villeController.text,
        nomGarage: _typeCompte == TypeCompte.mecanicien
            ? _nomGarageController.text
            : null,
        nomMecanicien: _typeCompte == TypeCompte.mecanicien
            ? _nomMecanicienController.text
            : null,
        adresse: _typeCompte == TypeCompte.mecanicien
            ? _adresseController.text
            : null,
        latitude: null,
        longitude: null,
        specialites: _typeCompte == TypeCompte.mecanicien
            ? _specialitesSelectionnees.toList()
            : null,
        horaires: _typeCompte == TypeCompte.mecanicien
            ? _construireHoraires()
            : null,
        estDisponible: _estDisponible,
      );

      // La position sera tout de même confirmée après vérification.
      await ServicePreferences.garderAtelier(null);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t('compte_cree_succes'),
          ),
          backgroundColor: CouleursMecanobf.vertForet,
        ),
      );

      // Pour un mécanicien : vérification IA puis confirmation
      // de la position au garage.
      if (_typeCompte == TypeCompte.mecanicien) {
        await _lancerParcoursVerification();

        if (!mounted) {
          return;
        }
      }

      // Après l'inscription, on propose de télécharger la carte
      // de la ville choisie, pour utiliser l'application même
      // sans internet. Les cartes hors-ligne ne fonctionnent pas
      // sur le web : on ne propose rien dans ce cas.
      if (!kIsWeb) {
        final bool telechargerCarte =
            await _proposerTelechargementCarte();

        if (telechargerCarte && mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (BuildContext context) {
                return EcranCartesHorsLigne(
                  villeADemarrer: _villeController.text.trim(),
                );
              },
            ),
          );

          return;
        }
      }

      Navigator.of(context).pop();
    } on AuthRetryableFetchException {
      await _garderHorsLigne();
    } on AuthException catch (erreur) {
      _afficherErreur(erreur.message);
    } on PostgrestException catch (erreur) {
      _afficherErreur(
        _tp(
          'erreur_profil_non_enregistre',
          <String, String>{'erreur': erreur.message},
        ),
      );
    } catch (erreur) {
      _afficherErreur(
        _tp(
          'erreur_inattendue',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _chargement = false;
        });
      }
    }
  }

  /// Propose de télécharger la carte de la ville choisie à
  /// l'inscription. Retourne vrai si l'utilisateur accepte.
  Future<bool> _proposerTelechargementCarte() async {
    final String ville = _villeController.text.trim();

    if (ville.isEmpty) {
      return false;
    }

    final bool? choix = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            _tp(
              'proposer_carte_titre',
              <String, String>{'ville': ville},
            ),
          ),
          content: Text(
            _tp(
              'proposer_carte_message',
              <String, String>{'ville': ville},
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
              child: Text(_t('telecharger')),
            ),
          ],
        );
      },
    );

    return choix == true;
  }

  void _afficherErreur(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: CouleursMecanobf.rougeBrique,
      ),
    );
  }

  Widget _construireChoixLangue() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          _t('langue'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          style: _styleSegmentation,
          segments: <ButtonSegment<String>>[
            ButtonSegment<String>(
              value: 'fr',
              label: Text(_t('langue_francais')),
            ),
            ButtonSegment<String>(
              value: 'dyu',
              label: Text(_t('langue_dioula')),
            ),
            ButtonSegment<String>(
              value: 'mos',
              label: Text(_t('langue_moore')),
            ),
          ],
          selected: <String>{_langueChoisie},
          onSelectionChanged: (Set<String> selection) {
            _choisirLangue(selection.first);
          },
        ),
      ],
    );
  }

  Widget _construireChoixTypeCompte() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          _t('je_suis'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SegmentedButton<TypeCompte>(
          style: _styleSegmentation,
          segments: <ButtonSegment<TypeCompte>>[
            ButtonSegment<TypeCompte>(
              value: TypeCompte.client,
              label: Text(_t('client')),
              icon: const Icon(Icons.person_outline),
            ),
            ButtonSegment<TypeCompte>(
              value: TypeCompte.mecanicien,
              label: Text(_t('mecanicien')),
              icon: const Icon(Icons.build_outlined),
            ),
          ],
          selected: <TypeCompte>{_typeCompte},
          onSelectionChanged: (Set<TypeCompte> selection) {
            setState(() {
              _typeCompte = selection.first;
            });
          },
        ),
      ],
    );
  }

  Widget _construireChampsMecanicien() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 32),
        Text(
          _t('infos_mecanicien'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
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
            if (_typeCompte == TypeCompte.mecanicien &&
                (valeur == null || valeur.trim().length < 2)) {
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
          controller: _adresseController,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: _t('adresse_garage'),
            prefixIcon: const Icon(
              Icons.location_on_outlined,
              color: CouleursMecanobf.vertForet,
            ),
          ),
          validator: (String? valeur) {
            if (_typeCompte == TypeCompte.mecanicien &&
                (valeur == null || valeur.trim().length < 3)) {
              return _t('erreur_adresse_garage');
            }

            return null;
          },
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _capturerAtelier,
          icon: const Icon(Icons.my_location),
          label: Text(
            _position == null
                ? 'Enregistrer la position de l’atelier'
                : '${_position!.latitude.toStringAsFixed(5)}, '
                    '${_position!.longitude.toStringAsFixed(5)}',
          ),
        ),
        const SizedBox(height: 20),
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
                Icons.verified_user_outlined,
                color: CouleursMecanobf.vertLime,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _t('inscription_verification_info'),
                  style: TextStyle(
                    fontSize: 14,
                    color: CouleursMecanobf.blancCasse
                        .withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _t('specialites'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_t('specialite_moto')),
          value: _specialitesSelectionnees.contains('moto'),
          onChanged: (bool? valeur) {
            _modifierSpecialite('moto', valeur ?? false);
          },
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_t('specialite_voiture')),
          value: _specialitesSelectionnees.contains('voiture'),
          onChanged: (bool? valeur) {
            _modifierSpecialite('voiture', valeur ?? false);
          },
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_t('specialite_camion')),
          value: _specialitesSelectionnees.contains('camion'),
          onChanged: (bool? valeur) {
            _modifierSpecialite('camion', valeur ?? false);
          },
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_t('specialite_collage_chaud')),
          value: _specialitesSelectionnees.contains('collage_chaud'),
          onChanged: (bool? valeur) {
            _modifierSpecialite('collage_chaud', valeur ?? false);
          },
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_t('specialite_lavage')),
          value: _specialitesSelectionnees.contains('lavage'),
          onChanged: (bool? valeur) {
            _modifierSpecialite('lavage', valeur ?? false);
          },
        ),
        const SizedBox(height: 12),
        Text(
          _t('horaires_habituels'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _choisirHeureOuverture,
                icon: const Icon(Icons.wb_sunny_outlined),
                label: Text(
                  '${_t('ouverture')}\n${_formaterHeure(_heureOuverture)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _choisirHeureFermeture,
                icon: const Icon(Icons.nightlight_outlined),
                label: Text(
                  '${_t('fermeture')}\n${_formaterHeure(_heureFermeture)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_t('je_suis_disponible')),
          value: _estDisponible,
          onChanged: (bool valeur) {
            setState(() {
              _estDisponible = valeur;
            });
          },
        ),
      ],
    );
  }

  void _modifierSpecialite(String specialite, bool selectionnee) {
    setState(() {
      if (selectionnee) {
        _specialitesSelectionnees.add(specialite);
      } else {
        _specialitesSelectionnees.remove(specialite);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color surfaceCarte =
        Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: CouleursMecanobf.vertForetProfond,
      body: Stack(
        children: <Widget>[
          FondVaguesMecanobf(
            hauteur: 210,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    IconButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      color: CouleursMecanobf.blancCasse,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: ApparitionDecaleeMecanobf(
                        decalageY: 14,
                        child: Text(
                          _t('creer_un_compte'),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: CouleursMecanobf.blancCasse,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 146),
              child: ApparitionDecaleeMecanobf(
                delai: const Duration(milliseconds: 80),
                duree: const Duration(milliseconds: 460),
                decalageY: 44,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: surfaceCarte,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color:
                            Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    24,
                    20,
                    32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 620,
                      ),
                      child: Form(
                        key: _cleFormulaire,
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      _t('infos_generales'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nomCompletController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: _t('nom_complet'),
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: CouleursMecanobf.vertForet,
                        ),
                      ),
                      validator: (String? valeur) {
                        if (valeur == null || valeur.trim().length < 2) {
                          return _t('erreur_nom_complet');
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: _t('adresse_email'),
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: CouleursMecanobf.vertForet,
                        ),
                      ),
                      validator: (String? valeur) {
                        if (valeur == null || valeur.trim().isEmpty) {
                          return _t('erreur_email_vide');
                        }

                        if (!valeur.contains('@')) {
                          return _t('erreur_email_invalide');
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _telephoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: _t('numero_telephone'),
                        hintText: '+226 70 00 00 00',
                        prefixIcon: const Icon(
                          Icons.phone_outlined,
                          color: CouleursMecanobf.vertForet,
                        ),
                      ),
                      validator: (String? valeur) {
                        if (valeur == null || valeur.trim().length < 6) {
                          return _t('erreur_telephone_invalide');
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _villeController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: _t('ville_principale'),
                        hintText: 'Ouagadougou',
                        prefixIcon: const Icon(
                          Icons.location_city_outlined,
                          color: CouleursMecanobf.vertForet,
                        ),
                      ),
                      validator: (String? valeur) {
                        if (valeur == null || valeur.trim().length < 2) {
                          return _t('erreur_ville_vide');
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 32),
                    _construireChoixLangue(),
                    const SizedBox(height: 32),
                    _construireChoixTypeCompte(),
                    if (_typeCompte == TypeCompte.mecanicien)
                      _construireChampsMecanicien(),
                    const SizedBox(height: 32),
                    Text(
                      _t('securite_compte'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _motDePasseController,
                      obscureText: !_motDePasseVisible,
                      decoration: InputDecoration(
                        labelText: _t('mot_de_passe'),
                        helperText: _t('mot_de_passe_aide'),
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                          color: CouleursMecanobf.vertForet,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _motDePasseVisible = !_motDePasseVisible;
                            });
                          },
                          icon: Icon(
                            _motDePasseVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (String? valeur) {
                        if (valeur == null || valeur.length < 6) {
                          return _t('erreur_mot_de_passe_court');
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmationMotDePasseController,
                      obscureText: !_confirmationVisible,
                      decoration: InputDecoration(
                        labelText: _t('confirmer_mot_de_passe'),
                        prefixIcon: const Icon(
                          Icons.lock_reset_outlined,
                          color: CouleursMecanobf.vertForet,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _confirmationVisible =
                                  !_confirmationVisible;
                            });
                          },
                          icon: Icon(
                            _confirmationVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (String? valeur) {
                        if (valeur != _motDePasseController.text) {
                          return _t('erreur_mots_de_passe_differents');
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _chargement ? null : _sInscrire,
                      child: _chargement
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: CouleursMecanobf.vertForet,
                              ),
                            )
                          : Text(_t('creer_mon_compte')),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _t('inscription_consentement'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
        ],
      ),
    );
  }
}
