import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/services/service_verification.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';

/// Écran de vérification par IA (étape 10, étape 2 du parcours).
///
/// L'assistant discute avec le mécanicien : il lui pose 4
/// questions sur son métier, puis lui demande une photo de son
/// lieu de travail. L'IA analyse les réponses et la photo, puis
/// donne son verdict : vérifié, à vérifier par l'administrateur,
/// ou refusé.
///
/// L'écran retourne vrai si le parcours est terminé (vérifié ou
/// à vérifier) : l'inscription continue alors avec la
/// confirmation GPS au garage. Il retourne faux si le
/// mécanicien abandonne ou si la vérification est refusée : il
/// pourra la refaire plus tard depuis son espace.
class EcranVerificationIA extends StatefulWidget {
  const EcranVerificationIA({super.key});

  @override
  State<EcranVerificationIA> createState() =>
      _EcranVerificationIAState();
}

class _EcranVerificationIAState extends State<EcranVerificationIA> {
  final ServiceVerification _serviceVerification =
      ServiceVerification();
  final ImagePicker _selecteurPhoto = ImagePicker();
  final TextEditingController _reponseController =
      TextEditingController();

  /// 0 = discussion, 1 = photo, 2 = analyse, 3 = résultat.
  int _etape = 0;

  /// Index de la question affichée (0 à 3).
  int _questionActuelle = 0;

  /// Réponses tapées, dans l'ordre des questions.
  final List<String> _reponses = <String>[];

  /// Photo du garage choisie (octets, pour l'aperçu et l'envoi).
  Uint8List? _octetsPhoto;
  XFile? _photoChoisie;

  /// Vrai quand l'IA est indisponible : on propose alors
  /// d'envoyer quand même pour vérification par l'administrateur.
  bool _secoursAdmin = false;

  bool _chargement = false;
  ResultatVerification? _resultat;

  static const List<String> _clesQuestions = <String>[
    'verification_question_1',
    'verification_question_2',
    'verification_question_3',
    'verification_question_4',
  ];

  /// Questions en français, telles qu'elles sont envoyées à l'IA.
  static const List<String> _questionsFrancais = <String>[
    'Qu’est-ce que vous réparez le plus souvent : des motos, '
        'des voitures, des camions ? Donnez des exemples.',
    'Quels outils utilisez-vous tous les jours dans votre '
        'garage ?',
    'Un client arrive avec une moto qui ne démarre pas. Que '
        'vérifiez-vous en premier, et pourquoi ?',
    'Racontez une panne difficile que vous avez déjà réparée, '
        'et comment vous vous y êtes pris.',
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
  void dispose() {
    _reponseController.dispose();
    super.dispose();
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Traduit un code d'erreur de vérification.
  String _messageErreur(VerificationException erreur) {
    switch (erreur.code) {
      case 'cle_api_manquante':
        return _t('verification_cle_api_manquante');
      case 'limite_atteinte':
        return _t('verification_limite_atteinte');
      case 'modele_indisponible':
        return _t('verification_modele_indisponible');
      case 'photo_trop_lourde':
        return _t('verification_photo_trop_lourde');
      case 'erreur_reseau':
        return _t('verification_erreur_reseau');
      default:
        return _tp(
          'verification_erreur',
          <String, String>{'erreur': erreur.detail},
        );
    }
  }

  /// Enregistre la réponse et passe à la question suivante,
  /// ou à l'étape photo après la dernière question.
  void _questionSuivante() {
    final String reponse = _reponseController.text.trim();

    if (reponse.length < 5) {
      _afficherMessage(_t('verification_reponse_trop_courte'));
      return;
    }

    setState(() {
      _reponses.add(reponse);
      _reponseController.clear();

      if (_questionActuelle < _clesQuestions.length - 1) {
        _questionActuelle++;
      } else {
        _etape = 1;
      }
    });
  }

  Future<void> _choisirPhoto(ImageSource source) async {
    try {
      final XFile? photo =
          await _selecteurPhoto.pickImage(source: source);

      if (photo == null) {
        return;
      }

      final Uint8List octets = await photo.readAsBytes();

      if (octets.lengthInBytes >
          ServiceVerification.tailleMaxPhotoOctets) {
        _afficherMessage(_t('verification_photo_trop_lourde'));
        return;
      }

      setState(() {
        _photoChoisie = photo;
        _octetsPhoto = octets;
      });
    } catch (erreur) {
      _afficherMessage(
        _tp(
          'verification_erreur',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    }
  }

  /// Lance l'analyse : discussion + photo, puis enregistre
  /// le résultat. Si l'IA est indisponible, on propose le
  /// secours administrateur au lieu d'échouer.
  Future<void> _analyser() async {
    final XFile? photo = _photoChoisie;

    if (photo == null) {
      _afficherMessage(_t('verification_photo_manquante'));
      return;
    }

    setState(() {
      _etape = 2;
      _chargement = true;
      _secoursAdmin = false;
    });

    final List<EchangeVerification> echanges =
        <EchangeVerification>[
      for (int i = 0; i < _reponses.length; i++)
        EchangeVerification(
          question: _questionsFrancais[i],
          reponse: _reponses[i],
        ),
    ];

    try {
      final ResultatVerification resultat =
          await _serviceVerification.verifierMecanicien(
        echanges: echanges,
        photo: photo,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _resultat = resultat;
        _etape = 3;
      });
    } on VerificationException catch (erreur) {
      if (!mounted) {
        return;
      }

      // Clé manquante, limite atteinte, réseau : l'IA ne peut
      // pas travailler. On ne bloque pas le mécanicien : sa
      // photo et ses réponses partent pour l'administrateur.
      if (erreur.code == 'cle_api_manquante' ||
          erreur.code == 'limite_atteinte' ||
          erreur.code == 'erreur_reseau') {
        setState(() {
          _secoursAdmin = true;
          _etape = 3;
        });
      } else {
        setState(() {
          _etape = 1;
        });
        _afficherMessage(_messageErreur(erreur));
      }
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      setState(() {
        _etape = 1;
      });
      _afficherMessage(
        _tp(
          'verification_erreur',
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

  /// Envoie quand même pour vérification par l'administrateur.
  Future<void> _envoyerPourAdmin() async {
    setState(() {
      _chargement = true;
    });

    try {
      final ResultatVerification resultat =
          await _serviceVerification.marquerAVerifier(
        photo: _photoChoisie,
        motif: 'Vérification IA indisponible : '
            'l’administrateur doit regarder la photo et '
            'les réponses.',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _resultat = resultat;
        _secoursAdmin = false;
        _etape = 3;
      });
    } on VerificationException catch (erreur) {
      if (mounted) {
        _afficherMessage(_messageErreur(erreur));
      }
    } catch (erreur) {
      if (mounted) {
        _afficherMessage(
          _tp(
            'verification_erreur',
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

  /// Recommence la vérification après un refus.
  void _refaireVerification() {
    setState(() {
      _etape = 0;
      _questionActuelle = 0;
      _reponses.clear();
      _reponseController.clear();
      _octetsPhoto = null;
      _photoChoisie = null;
      _resultat = null;
      _secoursAdmin = false;
    });
  }

  Widget _construireBulleAssistant(String texte) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CouleursMecanobf.vertForet,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _t('verification_assistant_nom'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: CouleursMecanobf.vertLime,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              texte,
              style: const TextStyle(
                fontSize: 15,
                color: CouleursMecanobf.blancCasse,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construireBulleUtilisateur(String texte) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: CouleursMecanobf.bordure,
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(4),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: Text(
          texte,
          style: const TextStyle(
            fontSize: 15,
            color: CouleursMecanobf.encre,
          ),
        ),
      ),
    );
  }

  Widget _construireDiscussion() {
    final List<Widget> bulles = <Widget>[];

    for (int i = 0; i <= _questionActuelle; i++) {
      bulles.add(
        _construireBulleAssistant(
          _t(_clesQuestions[i]),
        ),
      );

      if (i < _reponses.length) {
        bulles.add(
          _construireBulleUtilisateur(_reponses[i]),
        );
      }
    }

    final bool derniereQuestion =
        _questionActuelle == _clesQuestions.length - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: bulles,
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(
                color: CouleursMecanobf.bordureLegere,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _reponseController,
                maxLines: 4,
                minLines: 2,
                textCapitalization:
                    TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: _t('verification_votre_reponse'),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _questionSuivante,
                child: Text(
                  derniereQuestion
                      ? _t('verification_continuer_photo')
                      : _t('verification_question_suivante'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _construirePhoto() {
    final Uint8List? octets = _octetsPhoto;

    return ListView(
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
                Icons.photo_camera_outlined,
                color: CouleursMecanobf.vertLime,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _t('verification_photo_titre'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CouleursMecanobf.blancCasse,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _t('verification_photo_message'),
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
        if (octets != null) ...<Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              octets,
              height: 260,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _t('verification_photo_envoyee'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: CouleursMecanobf.vertForet,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    _choisirPhoto(ImageSource.camera),
                icon: const Icon(Icons.photo_camera),
                label: Text(_t('verification_photo_prendre')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    _choisirPhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(_t('verification_photo_choisir')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _chargement || octets == null
              ? null
              : _analyser,
          child: _chargement
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: CouleursMecanobf.vertForet,
                  ),
                )
              : Text(_t('verification_photo_envoyer')),
        ),
      ],
    );
  }

  Widget _construireAnalyse() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              _t('verification_en_cours'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _construireSecoursAdmin() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(
              Icons.admin_panel_settings_outlined,
              size: 56,
              color: CouleursMecanobf.ambre,
            ),
            const SizedBox(height: 16),
            Text(
              _t('verification_cle_api_manquante'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed:
                  _chargement ? null : _envoyerPourAdmin,
              child: _chargement
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: CouleursMecanobf.vertForet,
                      ),
                    )
                  : Text(_t('verification_envoyer_admin')),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(_t('verification_terminer_plus_tard')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construireResultat() {
    final ResultatVerification? resultat = _resultat;

    if (resultat == null) {
      return _construireSecoursAdmin();
    }

    final IconData icone;
    final Color couleur;
    final String titre;
    final String message;

    switch (resultat.statut) {
      case 'verifie':
        icone = Icons.verified;
        couleur = CouleursMecanobf.vertForet;
        titre = _t('verification_verifie_titre');
        message = _t('verification_verifie_message');
      case 'refuse':
        icone = Icons.cancel_outlined;
        couleur = CouleursMecanobf.rougeBrique;
        titre = _t('verification_refuse_titre');
        message = _tp(
          'verification_refuse_message',
          <String, String>{'motif': resultat.motif},
        );
      case 'a_verifier':
      default:
        icone = Icons.hourglass_top;
        couleur = CouleursMecanobf.ambre;
        titre = _t('verification_a_verifier_titre');
        message = _t('verification_a_verifier_message');
    }

    final bool termine =
        resultat.statut == 'verifie' ||
            resultat.statut == 'a_verifier';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icone,
              size: 64,
              color: couleur,
            ),
            const SizedBox(height: 16),
            Text(
              titre,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 28),
            if (termine)
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(true),
                child: Text(
                  _t('verification_continuer_position'),
                ),
              )
            else ...<Widget>[
              FilledButton(
                onPressed: _refaireVerification,
                child: Text(_t('verification_refaire')),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(false),
                child: Text(
                  _t('verification_terminer_plus_tard'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String titre;

    switch (_etape) {
      case 1:
        titre = _t('verification_etape_photo');
      case 2:
        titre = _t('verification_titre');
      case 3:
        titre = _t('verification_titre');
      case 0:
      default:
        titre = _t('verification_etape_discussion');
    }

    final Widget corps;

    if (_etape == 3 && _secoursAdmin) {
      corps = _construireSecoursAdmin();
    } else {
      switch (_etape) {
        case 1:
          corps = _construirePhoto();
        case 2:
          corps = _construireAnalyse();
        case 3:
          corps = _construireResultat();
        case 0:
        default:
          corps = _construireDiscussion();
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(titre),
        automaticallyImplyLeading: _etape != 2,
      ),
      body: SafeArea(child: corps),
    );
  }
}
