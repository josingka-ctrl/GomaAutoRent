
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'config/api_config.dart';
import 'screens/admin_dashboard.dart';
import 'screens/client_dashboard.dart';
import 'screens/register_screen.dart';

void main() {
  runApp(const GomaAutoRent());
}

class GomaAutoRent extends StatelessWidget {
  const GomaAutoRent({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GomaAutoRent',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF123B70),
        ),
        useMaterial3: true,
      ),

      home: const LoginPage(),
    );
  }
}

// PAGE DE CONNEXION

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const bleu = Color(0xFF123B70);

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool masquerMotDePasse = true;
  bool chargement = false;

  // CONNEXION A L'API LARAVEL

  Future<void> connexion() async {
    if (chargement) return;
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      chargement = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/login'),

        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },

        body: jsonEncode({
          'email': emailController.text.trim(),
          'password': passwordController.text,
        }),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (response.statusCode == 200 &&
          data['token'] is String &&
          data['user'] is Map) {

        final String token = data['token'];
        final user = data['user'];

        final String nom =
            user['name']?.toString() ?? 'Utilisateur';

        final String role =
            user['role']?.toString() ?? '';

        if (role != 'admin' && role != 'client') {
          afficherMessage(
            'Rôle utilisateur non reconnu.',
            Colors.red,
          );
          return;
        }

        passwordController.clear();

        // REDIRECTION ADMINISTRATEUR

        if (role == 'admin') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => AdminDashboard(
                nom: nom,
                token: token,
              ),
            ),
          );
        }

        // REDIRECTION CLIENT

        else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => ClientDashboard(
                nom: nom,
                token: token,
              ),
            ),
          );
        }
      } else {
        afficherMessage(
          data['message']?.toString() ??
              'Échec de la connexion.',
          Colors.red,
        );
      }
    } catch (e) {
      if (!mounted) return;

      afficherMessage(
        'Erreur de communication avec le serveur.',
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

  // OUVRIR LE FORMULAIRE D'INSCRIPTION

  Future<void> ouvrirInscription() async {
    if (chargement) return;

    FocusScope.of(context).unfocus();

    final resultat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );

    if (!mounted) return;

    if (resultat == true) {
      emailController.clear();
      passwordController.clear();

      afficherMessage(
        'Compte créé avec succès. '
        'Vous pouvez maintenant vous connecter.',
        Colors.green,
      );
    }
  }

  // AFFICHER LES MESSAGES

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
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // LIBERATION DES CONTROLEURS

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();

    super.dispose();
  }

  // INTERFACE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9EFF6),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: Container(
              constraints: const BoxConstraints(
                maxWidth: 400,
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
                      Icons.directions_car,
                      size: 80,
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

                    const Text(
                      'Location de véhicules à Goma',

                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),

                    const SizedBox(height: 35),

                    const Text(
                      'Connexion',

                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: bleu,
                      ),
                    ),

                    const SizedBox(height: 25),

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

                        if (!value.contains('@')) {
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
                          return 'Saisissez votre mot de passe';
                        }

                        return null;
                      },

                      onFieldSubmitted: (_) {
                        if (!chargement) {
                          connexion();
                        }
                      },
                    ),

                    const SizedBox(height: 25),

                    // BOUTON CONNEXION

                    SizedBox(
                      width: double.infinity,
                      height: 50,

                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: bleu,
                          foregroundColor: Colors.white,
                        ),

                        onPressed:
                            chargement ? null : connexion,

                        child: chargement
                            ? const SizedBox(
                                width: 24,
                                height: 24,

                                child:
                                    CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 3,
                                ),
                              )
                            : const Text(
                                'Se connecter',

                                style: TextStyle(
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Divider(),

                    const SizedBox(height: 15),

                    const Text(
                      'Pas encore de compte ?',
                    ),

                    const SizedBox(height: 10),

                    // BOUTON CREER UN COMPTE

                    SizedBox(
                      width: double.infinity,
                      height: 48,

                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: bleu,

                          side: const BorderSide(
                            color: bleu,
                          ),
                        ),

                        onPressed: chargement
                            ? null
                            : ouvrirInscription,

                        icon: const Icon(
                          Icons.person_add,
                        ),

                        label: const Text(
                          'Créer un compte',
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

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
    );
  }
}
