import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/services/service_authentification.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import '../../widgets/animations_mecanobf.dart';
import '../parametres/ecran_choix_langue.dart';
import 'ecran_inscription.dart';

class EcranConnexion extends StatefulWidget {
  const EcranConnexion({
    required this.serviceAuthentification,
    super.key,
  });

  final ServiceAuthentification serviceAuthentification;

  @override
  State<EcranConnexion> createState() => _EcranConnexionState();
}

class _EcranConnexionState extends State<EcranConnexion> {
  final GlobalKey<FormState> _cleFormulaire = GlobalKey<FormState>();

  final TextEditingController _emailController =
      TextEditingController();
  final TextEditingController _motDePasseController =
      TextEditingController();

  bool _chargement = false;
  bool _motDePasseVisible = false;

  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  String _tp(String cle, Map<String, String> valeurs) {
    return Traductions.texteAvec(
      ServiceLangue.instance.langue,
      cle,
      valeurs,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _motDePasseController.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (!_cleFormulaire.currentState!.validate()) {
      return;
    }

    setState(() {
      _chargement = true;
    });

    try {
      await widget.serviceAuthentification.connecter(
        email: _emailController.text,
        motDePasse: _motDePasseController.text,
      );
    } on AuthException catch (erreur) {
      _afficherErreur(erreur.message);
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

  Future<void> _ouvrirInscription() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return EcranInscription(
            serviceAuthentification: widget.serviceAuthentification,
          );
        },
      ),
    );
  }

  Future<void> _ouvrirChoixLangue() async {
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
    final bool estSombre =
        Theme.of(context).brightness == Brightness.dark;
    final Color surfaceCarte =
        Theme.of(context).colorScheme.surface;
    final Color accentIcone = estSombre
        ? CouleursMecanobf.vertLime
        : CouleursMecanobf.vertForet;

    return Scaffold(
      backgroundColor: CouleursMecanobf.vertForetProfond,
      body: Stack(
        children: <Widget>[
          // Fond en vagues animées aux couleurs de MécanoBF.
          FondVaguesMecanobf(
            hauteur: MediaQuery.of(context).size.height * 0.42,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: CouleursMecanobf.vertLime,
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.build_rounded,
                                size: 20,
                                color: CouleursMecanobf.vertForet,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'MécanoBF',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color:
                                    CouleursMecanobf.blancCasse,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: _t('langue'),
                          onPressed: _ouvrirChoixLangue,
                          color: CouleursMecanobf.blancCasse,
                          icon: const Icon(Icons.language),
                        ),
                      ],
                    ),
                    const Spacer(),
                    ApparitionDecaleeMecanobf(
                      decalageY: 16,
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _t('connexion'),
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: CouleursMecanobf.blancCasse,
                              letterSpacing: -0.5,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _t('connexion_slogan'),
                            style: TextStyle(
                              fontSize: 15,
                              color: CouleursMecanobf.blancCasse
                                  .withValues(alpha: 0.88),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
          // Carte formulaire arrondie qui glisse depuis le bas.
          Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).size.height * 0.34,
              ),
              child: ApparitionDecaleeMecanobf(
                delai: const Duration(milliseconds: 90),
                duree: const Duration(milliseconds: 480),
                decalageY: 48,
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    minHeight:
                        MediaQuery.of(context).size.height * 0.66,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceCarte,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 480,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          22,
                          28,
                          22,
                          32,
                        ),
                        child: Form(
                          key: _cleFormulaire,
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.stretch,
                            children: <Widget>[
                              ApparitionDecaleeMecanobf(
                                delai: const Duration(
                                  milliseconds: 160,
                                ),
                                child: TextFormField(
                                  controller: _emailController,
                                  keyboardType:
                                      TextInputType.emailAddress,
                                  autofillHints: const <String>[
                                    AutofillHints.email,
                                  ],
                                  decoration: InputDecoration(
                                    labelText:
                                        _t('adresse_email'),
                                    prefixIcon: Icon(
                                      Icons.email_outlined,
                                      color: accentIcone,
                                    ),
                                  ),
                                  validator: (String? valeur) {
                                    if (valeur == null ||
                                        valeur.trim().isEmpty) {
                                      return _t(
                                        'erreur_email_vide',
                                      );
                                    }

                                    if (!valeur.contains('@')) {
                                      return _t(
                                        'erreur_email_invalide',
                                      );
                                    }

                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),
                              ApparitionDecaleeMecanobf(
                                delai: const Duration(
                                  milliseconds: 220,
                                ),
                                child: TextFormField(
                                  controller:
                                      _motDePasseController,
                                  obscureText:
                                      !_motDePasseVisible,
                                  autofillHints: const <String>[
                                    AutofillHints.password,
                                  ],
                                  decoration: InputDecoration(
                                    labelText:
                                        _t('mot_de_passe'),
                                    prefixIcon: Icon(
                                      Icons.lock_outline,
                                      color: accentIcone,
                                    ),
                                    suffixIcon: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _motDePasseVisible =
                                              !_motDePasseVisible;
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
                                    if (valeur == null ||
                                        valeur.isEmpty) {
                                      return _t(
                                        'erreur_mot_de_passe_vide',
                                      );
                                    }

                                    return null;
                                  },
                                  onFieldSubmitted: (_) {
                                    _seConnecter();
                                  },
                                ),
                              ),
                              const SizedBox(height: 24),
                              ApparitionDecaleeMecanobf(
                                delai: const Duration(
                                  milliseconds: 280,
                                ),
                                child: FilledButton(
                                  onPressed: _chargement
                                      ? null
                                      : _seConnecter,
                                  child: _chargement
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child:
                                              CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: CouleursMecanobf
                                                .vertForet,
                                          ),
                                        )
                                      : Text(_t('se_connecter')),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ApparitionDecaleeMecanobf(
                                delai: const Duration(
                                  milliseconds: 340,
                                ),
                                child: OutlinedButton(
                                  onPressed: _chargement
                                      ? null
                                      : _ouvrirInscription,
                                  child: Text(
                                    _t('creer_un_compte'),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              ApparitionDecaleeMecanobf(
                                delai: const Duration(
                                  milliseconds: 390,
                                ),
                                child: Text(
                                  _t('connexion_note_compte'),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall,
                                ),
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
          ),
        ],
      ),
    );
  }
}
