
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/api_config.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const bleu = Color(0xFF123B70);

  final formKey = GlobalKey<FormState>();

  final nomController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmationController = TextEditingController();

  bool chargement = false;
  bool masquerMotDePasse = true;
  bool masquerConfirmation = true;

  // INSCRIPTION DU CLIENT

  Future<void> inscription() async {
    if (chargement) return;
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      chargement = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/register'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'name': nomController.text.trim(),
          'email': emailController.text.trim(),
          'password': passwordController.text,
          'password_confirmation':
              confirmationController.text,
        }),
      ).timeout(const Duration(seconds: 20));

      if (!mounted) return;

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      // INSCRIPTION REUSSIE

      if (response.statusCode == 201 ||
          response.statusCode == 200) {

        // Révoquer le jeton éventuellement créé
        // par Laravel lors de l'inscription.

        final token = data['token'];

        if (token is String && token.isNotEmpty) {
          try {
            final logoutResponse = await http.post(
              Uri.parse('${ApiConfig.baseUrl}/logout'),
              headers: {
                'Accept': 'application/json',
                'Authorization': 'Bearer $token',
              },
            ).timeout(const Duration(seconds: 10));

            if (logoutResponse.statusCode != 200 &&
                logoutResponse.statusCode != 204 &&
                logoutResponse.statusCode != 401) {
              debugPrint(
                'Révocation du jeton non confirmée.',
              );
            }
          } catch (_) {
            debugPrint(
              'Révocation du jeton non confirmée.',
            );
          }
        }

        if (!mounted) return;

        passwordController.clear();
        confirmationController.clear();

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            return AlertDialog(
              icon: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 65,
              ),

              title: const Text(
                'Inscription réussie',
                textAlign: TextAlign.center,
              ),

              content: const Text(
                'Votre compte GomaAutoRent a été créé '
                'avec succès.\n\n'
                'Vous pouvez maintenant vous connecter '
                'avec votre adresse e-mail et votre '
                'mot de passe.',
                textAlign: TextAlign.center,
              ),

              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bleu,
                    foregroundColor: Colors.white,
                  ),

                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },

                  child: const Text('Se connecter'),
                ),
              ],
            );
          },
        );

        if (!mounted) return;

        Navigator.of(context).pop(true);
      }

      // ERREURS DE VALIDATION LARAVEL

      else if (response.statusCode == 422) {
        final erreurs = data['errors'];

        if (erreurs is Map) {
          final messages = <String>[];

          for (final valeur in erreurs.values) {
            if (valeur is List) {
              messages.addAll(
                valeur.map((e) => e.toString()),
              );
            } else {
              messages.add(valeur.toString());
            }
          }

          afficherMessage(
            messages.isEmpty
                ? 'Veuillez vérifier vos informations.'
                : messages.join('\n'),
            Colors.red,
          );
        } else {
          afficherMessage(
            data['message']?.toString() ??
                'Informations invalides.',
            Colors.red,
          );
        }
      } else {
        afficherMessage(
          data['message']?.toString() ??
              'Impossible de créer votre compte.',
          Colors.red,
        );
      }
    } catch (e) {
      if (!mounted) return;

      afficherMessage(
        'Impossible de confirmer l’inscription. '
        'Vérifiez votre connexion au serveur.',
        Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  // AFFICHER UN MESSAGE

  void afficherMessage(
    String message,
    Color couleur,
  ) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: couleur,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  // LIBERATION DES CONTROLEURS

  @override
  void dispose() {
    nomController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmationController.dispose();

    super.dispose();
  }

  // INTERFACE D'INSCRIPTION

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !chargement,

      child: Scaffold(
        backgroundColor: const Color(0xFFE9EFF6),

        appBar: AppBar(
          backgroundColor: bleu,
          foregroundColor: Colors.white,
          title: const Text('Créer un compte'),
        ),

        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),

              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 450,
                ),

                padding: const EdgeInsets.all(28),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),

                child: Form(
                  key: formKey,

                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      const Icon(
                        Icons.person_add_alt_1,
                        size: 75,
                        color: bleu,
                      ),

                      const SizedBox(height: 15),

                      const Text(
                        'GomaAutoRent',

                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: bleu,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Créez votre compte client',

                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 15,
                        ),
                      ),

                      const SizedBox(height: 30),

                      // NOM COMPLET

                      TextFormField(
                        controller: nomController,
                        enabled: !chargement,
                        textCapitalization:
                            TextCapitalization.words,

                        decoration: const InputDecoration(
                          labelText: 'Nom complet',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Saisissez votre nom';
                          }

                          if (value.trim().length < 3) {
                            return 'Nom trop court';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // ADRESSE EMAIL

                      TextFormField(
                        controller: emailController,
                        enabled: !chargement,

                        keyboardType:
                            TextInputType.emailAddress,

                        decoration: const InputDecoration(
                          labelText: 'Adresse e-mail',
                          prefixIcon: Icon(Icons.email),
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Saisissez votre e-mail';
                          }

                          final emailValide = RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          );

                          if (!emailValide.hasMatch(
                            value.trim(),
                          )) {
                            return 'Adresse e-mail invalide';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // MOT DE PASSE

                      TextFormField(
                        controller: passwordController,
                        enabled: !chargement,
                        obscureText: masquerMotDePasse,

                        decoration: InputDecoration(
                          labelText: 'Mot de passe',

                          prefixIcon:
                              const Icon(Icons.lock),

                          border:
                              const OutlineInputBorder(),

                          suffixIcon: IconButton(
                            icon: Icon(
                              masquerMotDePasse
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),

                            onPressed: () {
                              setState(() {
                                masquerMotDePasse =
                                    !masquerMotDePasse;
                              });
                            },
                          ),
                        ),

                        validator: (value) {
                          if (value == null ||
                              value.isEmpty) {
                            return 'Saisissez un mot de passe';
                          }

                          if (value.length < 8) {
                            return 'Minimum 8 caractères';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // CONFIRMATION DU MOT DE PASSE

                      TextFormField(
                        controller: confirmationController,
                        enabled: !chargement,
                        obscureText: masquerConfirmation,

                        decoration: InputDecoration(
                          labelText: 'Confirmer le mot de passe',

                          prefixIcon:
                              const Icon(Icons.lock_outline),

                          border:
                              const OutlineInputBorder(),

                          suffixIcon: IconButton(
                            icon: Icon(
                              masquerConfirmation
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),

                            onPressed: () {
                              setState(() {
                                masquerConfirmation =
                                    !masquerConfirmation;
                              });
                            },
                          ),
                        ),

                        validator: (value) {
                          if (value == null ||
                              value.isEmpty) {
                            return 'Confirmez le mot de passe';
                          }

                          if (value !=
                              passwordController.text) {
                            return 'Les mots de passe diffèrent';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 25),

                      // BOUTON INSCRIPTION

                      SizedBox(
                        width: double.infinity,
                        height: 50,

                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: bleu,
                            foregroundColor: Colors.white,
                          ),

                          onPressed: chargement
                              ? null
                              : inscription,

                          icon: chargement
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,

                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: bleu,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_add,
                                ),

                          label: Text(
                            chargement
                                ? 'Inscription en cours...'
                                : 'Créer mon compte',

                            style: const TextStyle(
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),

                      const Text(
                        'Vous avez déjà un compte ?',
                      ),

                      TextButton(
                        onPressed: chargement
                            ? null
                            : () {
                                Navigator.of(context).pop();
                              },

                        child: const Text(
                          'Se connecter',
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        '© 2026 GomaAutoRent',

                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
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
    );
  }
}
