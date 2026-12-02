
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/api_config.dart';

class ClientProfileScreen extends StatefulWidget {
  final String token;

  const ClientProfileScreen({
    super.key,
    required this.token,
  });

  @override
  State<ClientProfileScreen> createState() =>
      _ClientProfileScreenState();
}

class _ClientProfileScreenState
    extends State<ClientProfileScreen> {
  static const bleu = Color(0xFF123B70);

  bool chargement = true;
  String? erreur;

  Map<String, dynamic> utilisateur = {};

  @override
  void initState() {
    super.initState();
    chargerProfil();
  }

  // CHARGEMENT DU PROFIL DEPUIS LARAVEL

  Future<void> chargerProfil() async {
    if (!mounted || !chargement && false) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/user'),

        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        if (data is! Map) {
          throw const FormatException(
            'Format du profil invalide.',
          );
        }

        final profil = data['user'] ??
            data['data'] ??
            data;

        if (profil is! Map) {
          throw const FormatException(
            'Informations utilisateur invalides.',
          );
        }

        setState(() {
          utilisateur =
              Map<String, dynamic>.from(profil);
        });
      } else if (response.statusCode == 401) {
        setState(() {
          erreur =
              'Votre session a expiré. Reconnectez-vous.';
        });
      } else if (response.statusCode == 403) {
        setState(() {
          erreur = 'Accès non autorisé.';
        });
      } else {
        setState(() {
          erreur =
              'Impossible de charger votre profil.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erreur =
            'Erreur de communication avec Laravel.';
      });
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  // FORMATAGE DES DATES

  String afficherDate(dynamic valeur) {
    if (valeur == null) {
      return 'Non renseignée';
    }

    final date = DateTime.tryParse(
      valeur.toString(),
    );

    if (date == null) {
      return valeur.toString();
    }

    final jour =
        date.day.toString().padLeft(2, '0');

    final mois =
        date.month.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year}';
  }

  // RECUPERER LES INFORMATIONS

  String information(String cle) {
    final valeur =
        utilisateur[cle]?.toString().trim() ?? '';

    return valeur.isEmpty
        ? 'Non renseigné'
        : valeur;
  }

  // INITIALES DU CLIENT

  String get initiales {
    final nom =
        utilisateur['name']?.toString().trim() ?? '';

    if (nom.isEmpty) return 'C';

    final mots = nom.split(RegExp(r'\s+'));

    if (mots.length == 1) {
      return mots.first[0].toUpperCase();
    }

    return (
      mots.first[0] + mots.last[0]
    ).toUpperCase();
  }

  // LIBELLE DU ROLE

  String get role {
    switch (utilisateur['role']) {
      case 'client':
        return 'Client';

      case 'admin':
        return 'Administrateur';

      default:
        return 'Non renseigné';
    }
  }

  // LIGNE D'INFORMATION PERSONNELLE

  Widget ligneInformation(
    IconData icone,
    String titre,
    String valeur,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 8,
      ),

      leading: Container(
        padding: const EdgeInsets.all(10),

        decoration: BoxDecoration(
          color: const Color(0xFFE9EFF6),
          borderRadius: BorderRadius.circular(8),
        ),

        child: Icon(
          icone,
          color: bleu,
          size: 24,
        ),
      ),

      title: Text(
        titre,

        style: const TextStyle(
          fontSize: 13,
          color: Colors.grey,
        ),
      ),

      subtitle: Text(
        valeur,

        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  // EN-TETE DU PROFIL

  Widget enteteProfil() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        color: bleu,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: Colors.white,

            child: Text(
              initiales,

              style: const TextStyle(
                fontSize: 35,
                fontWeight: FontWeight.bold,
                color: bleu,
              ),
            ),
          ),

          const SizedBox(height: 18),

          Text(
            information('name'),

            textAlign: TextAlign.center,

            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            information('email'),

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 8,
            ),

            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.15,
              ),

              borderRadius:
                  BorderRadius.circular(20),
            ),

            child: Text(
              role,

              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // INFORMATIONS PERSONNELLES

  Widget informationsPersonnelles() {
    return Card(
      color: Colors.white,
      elevation: 2,

      child: Column(
        children: [
          ligneInformation(
            Icons.badge_outlined,
            'Identifiant du compte',
            information('id'),
          ),

          const Divider(height: 1),

          ligneInformation(
            Icons.person_outline,
            'Nom complet',
            information('name'),
          ),

          const Divider(height: 1),

          ligneInformation(
            Icons.email_outlined,
            'Adresse e-mail',
            information('email'),
          ),

          const Divider(height: 1),

          ligneInformation(
            Icons.account_circle_outlined,
            'Type de compte',
            role,
          ),

          const Divider(height: 1),

          ligneInformation(
            Icons.calendar_today,
            'Date d’inscription',
            afficherDate(
              utilisateur['created_at'],
            ),
          ),

          if (utilisateur['telephone'] != null) ...[
            const Divider(height: 1),

            ligneInformation(
              Icons.phone,
              'Téléphone',
              information('telephone'),
            ),
          ],

          if (utilisateur['adresse'] != null) ...[
            const Divider(height: 1),

            ligneInformation(
              Icons.location_on_outlined,
              'Adresse',
              information('adresse'),
            ),
          ],
        ],
      ),
    );
  }

  // INFORMATIONS DE SECURITE

  Widget securiteCompte() {
    return Card(
      color: Colors.white,
      elevation: 2,

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            const Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: bleu,
                  size: 30,
                ),

                SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'Sécurité du compte',

                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: bleu,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            const Text(
              'Votre mot de passe et votre jeton '
              'd’authentification ne sont pas affichés '
              'dans votre profil.',
            ),

            const SizedBox(height: 15),

            const Divider(),

            ligneInformation(
              Icons.verified_user_outlined,
              'Vérification de l’adresse e-mail',

              utilisateur['email_verified_at'] != null
                  ? 'Adresse vérifiée'
                  : 'Adresse non vérifiée',
            ),

            const Divider(),

            const Text(
              'Pour votre sécurité, ne communiquez '
              'jamais votre mot de passe à une '
              'autre personne.',

              style: TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INTERFACE EN CAS D'ERREUR

  Widget interfaceErreur() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(
              Icons.error_outline,
              size: 60,
              color: Colors.red,
            ),

            const SizedBox(height: 15),

            Text(
              erreur ?? 'Une erreur est survenue.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: chargerProfil,

              icon: const Icon(Icons.refresh),

              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  // INTERFACE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9EFF6),

      appBar: AppBar(
        backgroundColor: bleu,
        foregroundColor: Colors.white,

        title: const Text('Mon profil'),

        actions: [
          IconButton(
            tooltip: 'Actualiser',

            onPressed: chargement
                ? null
                : chargerProfil,

            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: chargement
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : erreur != null
              ? interfaceErreur()
              : RefreshIndicator(
                  onRefresh: chargerProfil,

                  child: SingleChildScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),

                    padding: const EdgeInsets.all(20),

                    child: Center(
                      child: Container(
                        constraints:
                            const BoxConstraints(
                          maxWidth: 700,
                        ),

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            enteteProfil(),

                            const SizedBox(height: 30),

                            const Text(
                              'Informations personnelles',

                              style: TextStyle(
                                fontSize: 22,
                                fontWeight:
                                    FontWeight.bold,
                                color: bleu,
                              ),
                            ),

                            const SizedBox(height: 15),

                            informationsPersonnelles(),

                            const SizedBox(height: 25),

                            securiteCompte(),

                            const SizedBox(height: 25),

                            SizedBox(
                              width: double.infinity,
                              height: 50,

                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context)
                                      .pop();
                                },

                                icon: const Icon(
                                  Icons.arrow_back,
                                ),

                                label: const Text(
                                  'Retour à l’accueil',
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),

                            const Center(
                              child: Text(
                                '© 2026 GomaAutoRent',

                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }
}
