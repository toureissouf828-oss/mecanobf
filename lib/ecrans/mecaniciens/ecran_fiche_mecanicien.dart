import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/avis.dart';
import '../../donnees/modeles/mecanicien.dart';
import '../../donnees/services/service_avis.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';

class EcranFicheMecanicien extends StatefulWidget {
  const EcranFicheMecanicien({
    required this.mecanicien,
    required this.latitudeUtilisateur,
    required this.longitudeUtilisateur,
    super.key,
  });

  final Mecanicien mecanicien;
  final double latitudeUtilisateur;
  final double longitudeUtilisateur;

  @override
  State<EcranFicheMecanicien> createState() =>
      _EcranFicheMecanicienState();
}

class _EcranFicheMecanicienState
    extends State<EcranFicheMecanicien> {
  final ServiceAvis _serviceAvis = ServiceAvis();

  List<Avis> _avis = <Avis>[];
  bool _chargementAvis = true;
  bool _peutLaisserAvis = false;
  bool _envoiAvis = false;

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
    _chargerAvis();
  }

  Future<void> _chargerAvis() async {
    setState(() {
      _chargementAvis = true;
    });

    try {
      final List<Avis> avis =
          await _serviceAvis.obtenirAvis(
        widget.mecanicien.id,
      );

      final bool peutLaisserAvis =
          await _serviceAvis.peutLaisserAvis(
        widget.mecanicien.id,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _avis = avis;
        _peutLaisserAvis = peutLaisserAvis;
      });
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      _afficherMessage(
        _tp(
          'erreur_charger_avis',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _chargementAvis = false;
        });
      }
    }
  }

  String _telephoneNettoye() {
    return widget.mecanicien.telephone
        .replaceAll(' ', '')
        .replaceAll('-', '')
        .replaceAll('(', '')
        .replaceAll(')', '');
  }

  String _telephoneWhatsApp() {
    String telephone = _telephoneNettoye();

    if (telephone.startsWith('0')) {
      telephone = '+226${telephone.substring(1)}';
    }

    if (!telephone.startsWith('+')) {
      telephone = '+226$telephone';
    }

    return telephone.replaceAll('+', '');
  }

  Future<void> _appeler() async {
    final Uri uri = Uri(
      scheme: 'tel',
      path: _telephoneNettoye(),
    );

    final bool ouvert = await launchUrl(uri);

    if (ouvert) {
      await _enregistrerContact('telephone');
    } else if (mounted) {
      _afficherMessage(
        _t('erreur_ouvrir_telephone'),
      );
    }
  }

  Future<void> _ouvrirWhatsApp() async {
    final Uri uri = Uri.https(
      'wa.me',
      '/${_telephoneWhatsApp()}',
      <String, String>{
        'text': _t('whatsapp_message'),
      },
    );

    final bool ouvert = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (ouvert) {
      await _enregistrerContact('whatsapp');
    } else if (mounted) {
      _afficherMessage(
        _t('erreur_ouvrir_whatsapp'),
      );
    }
  }

  Future<void> _enregistrerContact(String canal) async {
    try {
      await _serviceAvis.enregistrerContact(
        mecanicienId: widget.mecanicien.id,
        canal: canal,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _peutLaisserAvis = true;
      });
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_enregistrer_contact',
            <String, String>{'erreur': '$erreur'},
          ),
        );
      }
    }
  }

  Future<void> _ouvrirItineraire() async {
    final Uri uri = Uri.https(
      'www.google.com',
      '/maps/dir/',
      <String, String>{
        'api': '1',
        'origin':
            '${widget.latitudeUtilisateur},'
            '${widget.longitudeUtilisateur}',
        'destination':
            '${widget.mecanicien.latitude},'
            '${widget.mecanicien.longitude}',
        'travelmode': 'driving',
      },
    );

    final bool ouvert = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!ouvert && mounted) {
      _afficherMessage(
        _t('erreur_ouvrir_itineraire'),
      );
    }
  }

  Future<void> _ouvrirFormulaireAvis() async {
    int note = 5;
    final TextEditingController commentaireController =
        TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (BuildContext contexteDialogue) {
        return StatefulBuilder(
          builder: (
            BuildContext context,
            void Function(void Function()) actualiser,
          ) {
            return AlertDialog(
              title: Text(_t('laisser_un_avis')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      _t('votre_note'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: List<Widget>.generate(
                        5,
                        (int index) {
                          final int valeur = index + 1;

                          return IconButton(
                            onPressed: () {
                              actualiser(() {
                                note = valeur;
                              });
                            },
                            icon: Icon(
                              valeur <= note
                                  ? Icons.star
                                  : Icons.star_border,
                              color: CouleursMecanobf.ambre,
                              size: 34,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: commentaireController,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: _t('commentaire_facultatif'),
                        hintText: _t('avis_indice_commentaire'),
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.of(contexteDialogue).pop();
                  },
                  child: Text(_t('annuler')),
                ),
                FilledButton(
                  onPressed: _envoiAvis
                      ? null
                      : () async {
                          await _publierAvis(
                            note: note,
                            commentaire:
                                commentaireController.text,
                            fermerDialogue: () {
                              Navigator.of(
                                contexteDialogue,
                              ).pop();
                            },
                          );
                        },
                  child: _envoiAvis
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(_t('publier')),
                ),
              ],
            );
          },
        );
      },
    );

    commentaireController.dispose();
  }

  Future<void> _publierAvis({
    required int note,
    required String commentaire,
    required VoidCallback fermerDialogue,
  }) async {
    setState(() {
      _envoiAvis = true;
    });

    try {
      await _serviceAvis.publierAvis(
        mecanicienId: widget.mecanicien.id,
        note: note,
        commentaire: commentaire,
      );

      fermerDialogue();

      await _chargerAvis();

      if (mounted) {
        _afficherMessage(
          _t('avis_publie_merci'),
        );
      }
    } on PostgrestException catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_publier_avis',
            <String, String>{'erreur': erreur.message},
          ),
        );
      }
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'erreur_publier_avis',
            <String, String>{'erreur': '$erreur'},
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _envoiAvis = false;
        });
      }
    }
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _specialitesTexte() {
    return widget.mecanicien.specialites.map(
      (String specialite) {
        return Traductions.texte(
          ServiceLangue.instance.langue,
          'specialite_$specialite',
        );
      },
    ).join(', ');
  }

  String _horairesTexte() {
    const List<String> jours = <String>[
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche',
    ];

    final List<String> lignes = <String>[];

    for (final String jour in jours) {
      final dynamic horaire =
          widget.mecanicien.horaires[jour];

      if (horaire is Map) {
        lignes.add(
          '${_jourAbrege(jour)} : '
          '${horaire['ouverture'] ?? '--:--'} - '
          '${horaire['fermeture'] ?? '--:--'}',
        );
      }
    }

    return lignes.isEmpty
        ? _t('horaires_non_renseignes')
        : lignes.join('\n');
  }

  String _jourAbrege(String jour) {
    switch (jour) {
      case 'lundi':
        return _t('jour_abr_lun');
      case 'mardi':
        return _t('jour_abr_mar');
      case 'mercredi':
        return _t('jour_abr_mer');
      case 'jeudi':
        return _t('jour_abr_jeu');
      case 'vendredi':
        return _t('jour_abr_ven');
      case 'samedi':
        return _t('jour_abr_sam');
      case 'dimanche':
        return _t('jour_abr_dim');
      default:
        return jour;
    }
  }

  Widget _construireEtoiles(
    double note, {
    double taille = 20,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(
        5,
        (int index) {
          return Icon(
            index + 1 <= note
                ? Icons.star
                : Icons.star_border,
            color: CouleursMecanobf.ambre,
            size: taille,
          );
        },
      ),
    );
  }

  Widget _construireSectionAvis() {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _t('avis_clients'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (_peutLaisserAvis)
                  TextButton.icon(
                    onPressed: _ouvrirFormulaireAvis,
                    icon: const Icon(Icons.rate_review_outlined),
                    label: Text(_t('evaluer')),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Text(
                  widget.mecanicien.noteMoyenne
                      .toStringAsFixed(1),
                  style:
                      Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(width: 10),
                _construireEtoiles(
                  widget.mecanicien.noteMoyenne,
                ),
                const SizedBox(width: 8),
                Text(
                  '(${widget.mecanicien.nombreAvis})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (!_peutLaisserAvis)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _t('avis_contact_dabord'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 16),
            if (_chargementAvis)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_avis.isEmpty)
              Text(
                _t('aucun_avis'),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ..._avis.map(
                (Avis avis) => _construireAvis(avis),
              ),
          ],
        ),
      ),
    );
  }

  Widget _construireAvis(Avis avis) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const CircleAvatar(
                radius: 18,
                backgroundColor:
                    CouleursMecanobf.bordureLegere,
                child: Icon(
                  Icons.person,
                  size: 20,
                  color: CouleursMecanobf.texteSecondaire,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _t('client'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _construireEtoiles(
                avis.note.toDouble(),
                taille: 17,
              ),
            ],
          ),
          if (avis.commentaire != null &&
              avis.commentaire!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(
                left: 46,
                top: 7,
              ),
              child: Text(
                avis.commentaire!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(
              left: 46,
              top: 5,
            ),
            child: Text(
              _formaterDate(avis.createdAt),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  String _formaterDate(DateTime date) {
    final String jour =
        date.day.toString().padLeft(2, '0');
    final String mois =
        date.month.toString().padLeft(2, '0');
    final String annee = date.year.toString();

    return '$jour/$mois/$annee';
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

  /// Petit point de statut sur fond sombre : vert lime quand
  /// c'est ouvert ou disponible, brique clair quand c'est fermé.
  Widget _pointStatutSombre(bool actif) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: actif
            ? CouleursMecanobf.vertLime
            : const Color(0xFFE8A49A),
        shape: BoxShape.circle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Disponibilité calculée (étape 11) : mode automatique
    // (dans les horaires) ou mode manuel (l'interrupteur
    // du mécanicien). En mode automatique, on affiche aussi
    // le prochain changement (« Ferme à 18:00 »).
    final bool disponible =
        widget.mecanicien.estDisponibleMaintenant();
    final ProchainChangement? prochain =
        widget.mecanicien.prochainChangement();
    final String? texteChangement = prochain == null
        ? null
        : prochain.devientDisponible
            ? _tp(
                'ouvre_a_heure',
                <String, String>{'heure': prochain.heure},
              )
            : _tp(
                'ferme_a_heure',
                <String, String>{'heure': prochain.heure},
              );

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('fiche_mecanicien')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 680,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // En-tête vert forêt : le nom du garage, aligné
                  // à gauche, avec son état. C'est le moment de
                  // cet écran, tout le reste reste calme.
                  Container(
                    decoration: const BoxDecoration(
                      color: CouleursMecanobf.vertForet,
                      borderRadius: BorderRadius.all(
                        Radius.circular(20),
                      ),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: <Widget>[
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor:
                              CouleursMecanobf.vertLime,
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
                                widget.mecanicien.nomAffiche,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: CouleursMecanobf
                                      .blancCasse,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: <Widget>[
                                  _pointStatutSombre(disponible),
                                  const SizedBox(width: 6),
                                  Text(
                                    disponible
                                        ? _t('disponible')
                                        : _t('pas_disponible'),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: CouleursMecanobf
                                          .blancCasse
                                          .withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                              if (texteChangement != null) ...<Widget>[
                                const SizedBox(height: 4),
                                Text(
                                  texteChangement,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: CouleursMecanobf
                                        .blancCasse
                                        .withValues(alpha: 0.75),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _appeler,
                          icon: const Icon(Icons.phone),
                          label: Text(_t('appeler')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _ouvrirWhatsApp,
                          icon: const Icon(Icons.message),
                          label: const Text('WhatsApp'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _ouvrirItineraire,
                    icon: const Icon(Icons.directions),
                    label: Text(_t('voir_itineraire')),
                  ),
                  const SizedBox(height: 16),
                  _construireInformation(
                    icone: Icons.phone_outlined,
                    titre: _t('telephone'),
                    contenu: widget.mecanicien.telephone,
                  ),
                  _construireInformation(
                    icone: Icons.location_on_outlined,
                    titre: _t('adresse'),
                    contenu: widget.mecanicien.adresse,
                  ),
                  _construireInformation(
                    icone: Icons.category_outlined,
                    titre: _t('specialites'),
                    contenu: _specialitesTexte(),
                  ),
                  _construireInformation(
                    icone: Icons.schedule_outlined,
                    titre: _t('horaires'),
                    contenu: _horairesTexte(),
                  ),
                  if (widget.mecanicien.distanceKm != null)
                    _construireInformation(
                      icone: Icons.near_me_outlined,
                      titre: _t('distance'),
                      contenu:
                          '${widget.mecanicien.distanceKm!.toStringAsFixed(1)} km',
                    ),
                  _construireSectionAvis(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
