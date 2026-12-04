
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../main.dart';
import '../config/api_config.dart';
import 'vehicles_screen.dart';
import 'reservations_screen.dart';
import 'clients_screen.dart';
import 'statistiques_screen.dart';
import 'users_screen.dart';

class AdminDashboard extends StatefulWidget {
  final String nom;
  final String token;

  const AdminDashboard({
    super.key,
    required this.nom,
    required this.token,
  });

  @override
  State<AdminDashboard> createState() =>
      _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  static const bleu = Color(0xFF123B70);

  bool chargement = true;
  bool deconnexionEnCours = false;

  String? erreur;

  Map<String, dynamic> statistiques = {};
  List<dynamic> reservations = [];

  @override
  void initState() {
    super.initState();
    chargerStatistiques();
  }

  // DECONNEXION SECURISEE

  Future<void> deconnexion() async {
    if (deconnexionEnCours || !mounted) return;

    final confirmation = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.logout,
            color: Colors.red,
            size: 45,
          ),
          title: const Text(
            'Confirmation de déconnexion',
          ),
          content: const Text(
            'Souhaitez-vous vraiment vous '
            'déconnecter de GomaAutoRent ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Annuler'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              icon: const Icon(Icons.logout),
              label: const Text('Se déconnecter'),
            ),
          ],
        );
      },
    );

    if (confirmation != true || !mounted) return;

    setState(() {
      deconnexionEnCours = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/logout'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200 ||
          response.statusCode == 204 ||
          response.statusCode == 401) {

        statistiques.clear();
        reservations.clear();

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const LoginPage(),
          ),
          (route) => false,
        );
      } else {
        afficherMessage(
          'Déconnexion non confirmée par le serveur. '
          'Veuillez réessayer.',
          Colors.red,
        );
      }
    } catch (e) {
      if (!mounted) return;

      afficherMessage(
        'Impossible de joindre le serveur. '
        'Veuillez vérifier votre connexion et réessayer.',
        Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() {
          deconnexionEnCours = false;
        });
      }
    }
  }

  // MESSAGES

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
      ),
    );
  }

  // CHARGEMENT DES STATISTIQUES

  Future<void> chargerStatistiques() async {
    if (!mounted || deconnexionEnCours) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/dashboard'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      ).timeout(const Duration(seconds: 15));

      if (!mounted || deconnexionEnCours) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(
          utf8.decode(response.bodyBytes),
        ) as Map<String, dynamic>;

        setState(() {
          statistiques = data;
          reservations =
              data['reservations_recentes'] ?? [];
        });
      } else if (response.statusCode == 401) {
        setState(() {
          erreur = 'Session expirée. Reconnectez-vous.';
        });
      } else if (response.statusCode == 403) {
        setState(() {
          erreur = 'Accès non autorisé.';
        });
      } else {
        setState(() {
          erreur =
              'Impossible de charger les statistiques.';
        });
      }
    } catch (e) {
      if (!mounted || deconnexionEnCours) return;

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

  // GESTION DES VEHICULES

  Future<void> ouvrirVehicules() async {
    if (deconnexionEnCours) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => VehiclesScreen(
          token: widget.token,
        ),
      ),
    );

    if (mounted) {
      await chargerStatistiques();
    }
  }

  // GESTION DES RESERVATIONS

  Future<void> ouvrirReservations() async {
    if (deconnexionEnCours) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReservationsScreen(
          token: widget.token,
        ),
      ),
    );

    if (mounted) {
      await chargerStatistiques();
    }
  }

  // GESTION DES CLIENTS

  Future<void> ouvrirClients() async {
    if (deconnexionEnCours) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ClientsScreen(
          token: widget.token,
        ),
      ),
    );

    if (mounted) {
      await chargerStatistiques();
    }
  }

  Future<void> ouvrirUtilisateurs() async {
    if (deconnexionEnCours) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => UsersScreen(token: widget.token),
      ),
    );
  }

  // STATISTIQUES DETAILLEES

  Future<void> ouvrirStatistiques() async {
    if (deconnexionEnCours) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StatistiquesScreen(
          token: widget.token,
        ),
      ),
    );

    if (mounted) {
      await chargerStatistiques();
    }
  }

  // LIBELLES DES STATUTS

  String libelleStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return 'En attente';

      case 'confirmee':
        return 'Confirmée';

      case 'refusee':
        return 'Refusée';

      case 'annulee':
        return 'Annulée';

      case 'terminee':
        return 'Terminée';

      default:
        return statut;
    }
  }

  // COULEURS DES STATUTS

  Color couleurStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return Colors.orange;

      case 'confirmee':
        return Colors.green;

      case 'refusee':
        return Colors.red;

      case 'annulee':
        return Colors.grey;

      case 'terminee':
        return Colors.blue;

      default:
        return Colors.black;
    }
  }

  // INTERFACE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final grandEcran =
            constraints.maxWidth >= 800;

        return PopScope(
          canPop: !deconnexionEnCours,

          child: Scaffold(
            backgroundColor:
                const Color(0xFFE9EFF6),

            appBar: AppBar(
              backgroundColor: bleu,
              foregroundColor: Colors.white,

              title: const Text(
                'GomaAutoRent - Administration',
              ),

              actions: [
                IconButton(
                  tooltip: 'Actualiser',

                  onPressed: chargement ||
                          deconnexionEnCours
                      ? null
                      : chargerStatistiques,

                  icon: const Icon(Icons.refresh),
                ),

                IconButton(
                  tooltip: 'Déconnexion',

                  onPressed: deconnexionEnCours
                      ? null
                      : deconnexion,

                  icon: const Icon(Icons.logout),
                ),
              ],
            ),

            drawer: grandEcran ||
                    deconnexionEnCours
                ? null
                : Drawer(
                    child: menu(false),
                  ),

            body: Stack(
              children: [
                Row(
                  children: [
                    if (grandEcran)
                      SizedBox(
                        width: 240,
                        child: menu(true),
                      ),

                    Expanded(
                      child: contenuDashboard(),
                    ),
                  ],
                ),

                if (deconnexionEnCours)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black54,

                      child: Center(
                        child: Card(
                          child: Padding(
                            padding:
                                const EdgeInsets.all(30),

                            child: Column(
                              mainAxisSize:
                                  MainAxisSize.min,

                              children: [
                                const CircularProgressIndicator(
                                  color: bleu,
                                ),

                                const SizedBox(height: 20),

                                const Text(
                                  'Déconnexion en cours...',
                                  style: TextStyle(
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // CONTENU DU TABLEAU DE BORD

  Widget contenuDashboard() {
    if (chargement) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(
                Icons.error_outline,
                size: 55,
                color: Colors.red,
              ),

              const SizedBox(height: 15),

              Text(
                erreur!,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 15),

              ElevatedButton(
                onPressed: deconnexionEnCours
                    ? null
                    : chargerStatistiques,
                child: const Text('Réessayer'),
              ),

              TextButton.icon(
                onPressed: deconnexionEnCours
                    ? null
                    : deconnexion,

                icon: const Icon(Icons.logout),

                label: const Text(
                  'Retour à la connexion',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, contraintes) {
        final largeur = contraintes.maxWidth;

        final colonnes = largeur >= 700
            ? 4
            : largeur >= 320
                ? 2
                : 1;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Text(
                'Bienvenue, ${widget.nom}',

                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: bleu,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Tableau de bord administratif',

                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 25),

              GridView.count(
                shrinkWrap: true,

                physics:
                    const NeverScrollableScrollPhysics(),

                crossAxisCount: colonnes,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 140,

                children: [
                  carteStatistique(
                    'Véhicules',
                    'total_vehicules',
                    Icons.directions_car,
                    Colors.blue,
                    ouvrirVehicules,
                  ),

                  carteStatistique(
                    'Disponibles',
                    'vehicules_disponibles',
                    Icons.check_circle,
                    Colors.green,
                    ouvrirVehicules,
                  ),

                  carteStatistique(
                    'Réservations',
                    'total_reservations',
                    Icons.calendar_month,
                    Colors.orange,
                    ouvrirReservations,
                  ),

                  carteStatistique(
                    'Clients',
                    'total_clients',
                    Icons.people,
                    Colors.purple,
                    ouvrirClients,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // STATISTIQUES DETAILLEES

              SizedBox(
                width: double.infinity,

                child: Card(
                  color: bleu,
                  elevation: 3,
                  clipBehavior: Clip.antiAlias,

                  child: InkWell(
                    onTap: ouvrirStatistiques,

                    child: const Padding(
                      padding: EdgeInsets.all(20),

                      child: Row(
                        children: [
                          Icon(
                            Icons.analytics_outlined,
                            color: Colors.white,
                            size: 40,
                          ),

                          SizedBox(width: 15),

                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                Text(
                                  'Statistiques détaillées',

                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),

                                SizedBox(height: 5),

                                Text(
                                  'Analyser les locations, '
                                  'les clients et les montants.',

                                  style: TextStyle(
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Icon(
                            Icons.chevron_right,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'Situation des réservations',

                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: bleu,
                ),
              ),

              const SizedBox(height: 15),

              Card(
                color: Colors.white,

                child: Column(
                  children: [
                    ligneStatistique(
                      'En attente',
                      'reservations_en_attente',
                      Colors.orange,
                    ),

                    ligneStatistique(
                      'Confirmées',
                      'reservations_confirmees',
                      Colors.green,
                    ),

                    ligneStatistique(
                      'Refusées',
                      'reservations_refusees',
                      Colors.red,
                    ),

                    ligneStatistique(
                      'Annulées',
                      'reservations_annulees',
                      Colors.grey,
                    ),

                    ligneStatistique(
                      'Terminées',
                      'reservations_terminees',
                      Colors.blue,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // RESERVATIONS RECENTES

              const Text(
                'Réservations récentes',

                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: bleu,
                ),
              ),

              const SizedBox(height: 10),

              TextButton.icon(
                onPressed: ouvrirReservations,

                icon: const Icon(
                  Icons.calendar_month,
                ),

                label: const Text(
                  'Voir toutes les réservations',
                ),
              ),

              const SizedBox(height: 10),

              if (reservations.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(25),

                    child: Center(
                      child: Text('Aucune réservation'),
                    ),
                  ),
                )
              else
                ...reservations.map((reservation) {
                  final statut =
                      reservation['statut']?.toString()
                          ?? '-';

                  final client =
                      reservation['user']?['name']
                          ?? 'Client';

                  final vehicule =
                      reservation['vehicle'];

                  final nomVehicule =
                      ('${vehicule?['marque'] ?? ''} '
                      '${vehicule?['modele'] ?? ''}')
                          .trim();

                  return Card(
                    color: Colors.white,

                    child: ListTile(
                      leading: const Icon(
                        Icons.calendar_month,
                        color: bleu,
                      ),

                      title: Text(
                        'Réservation N° ${reservation['id']}',
                      ),

                      subtitle: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Text('Client : $client'),

                          if (nomVehicule.isNotEmpty)
                            Text(nomVehicule),

                          Text(
                            libelleStatut(statut),

                            style: TextStyle(
                              color: couleurStatut(statut),

                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      trailing: const Icon(
                        Icons.chevron_right,
                      ),

                      onTap: ouvrirReservations,
                    ),
                  );
                }),

              const SizedBox(height: 30),

              const Center(
                child: Text(
                  '© 2026 GomaAutoRent',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ),

              const SizedBox(height: 15),
            ],
          ),
        );
      },
    );
  }

  // CARTE STATISTIQUE

  Widget carteStatistique(
    String titre,
    String cle,
    IconData icone,
    Color couleur,
    VoidCallback? action,
  ) {
    return Card(
      color: Colors.white,
      elevation: 2,
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: deconnexionEnCours ? null : action,

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(
              icone,
              size: 32,
              color: couleur,
            ),

            const SizedBox(height: 8),

            Text(
              '${statistiques[cle] ?? '-'}',

              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              titre,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // LIGNE STATISTIQUE

  Widget ligneStatistique(
    String titre,
    String cle,
    Color couleur,
  ) {
    return ListTile(
      leading: Icon(
        Icons.circle,
        color: couleur,
        size: 15,
      ),

      title: Text(titre),

      trailing: Text(
        '${statistiques[cle] ?? '-'}',

        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // MENU ADMINISTRATEUR

  Widget menu(bool grandEcran) {
    return Container(
      color: Colors.white,

      child: ListView(
        padding: EdgeInsets.zero,

        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              color: bleu,
            ),

            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,

              children: [
                const Icon(
                  Icons.admin_panel_settings,
                  size: 50,
                  color: Colors.white,
                ),

                const SizedBox(height: 10),

                const Text(
                  'Administration',

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  widget.nom,

                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          elementMenu(
            Icons.dashboard,
            'Tableau de bord',
            'dashboard',
            grandEcran,
          ),

          elementMenu(
            Icons.directions_car,
            'Véhicules',
            'vehicules',
            grandEcran,
          ),

          elementMenu(
            Icons.calendar_month,
            'Réservations',
            'reservations',
            grandEcran,
          ),

          elementMenu(
            Icons.people,
            'Clients',
            'clients',
            grandEcran,
          ),

          elementMenu(
            Icons.manage_accounts,
            'Utilisateurs',
            'utilisateurs',
            grandEcran,
          ),

          elementMenu(
            Icons.bar_chart,
            'Statistiques',
            'statistiques',
            grandEcran,
          ),

          const Divider(),

          elementMenu(
            Icons.logout,
            'Déconnexion',
            'logout',
            grandEcran,
          ),
        ],
      ),
    );
  }

  // NAVIGATION DU MENU

  Widget elementMenu(
    IconData icone,
    String titre,
    String destination,
    bool grandEcran,
  ) {
    final estDeconnexion = destination == 'logout';

    return ListTile(
      enabled: !deconnexionEnCours,

      leading: Icon(
        icone,
        color: estDeconnexion
            ? Colors.red
            : bleu,
      ),

      title: Text(
        titre,

        style: TextStyle(
          color: estDeconnexion
              ? Colors.red
              : Colors.black87,

          fontWeight: estDeconnexion
              ? FontWeight.bold
              : FontWeight.normal,
        ),
      ),

      onTap: deconnexionEnCours
          ? null
          : () async {
              if (!grandEcran) {
                Navigator.of(context).pop();
              }

              if (!mounted) return;

              switch (destination) {
                case 'dashboard':
                  if (!chargement) {
                    await chargerStatistiques();
                  }
                  break;

                case 'vehicules':
                  await ouvrirVehicules();
                  break;

                case 'reservations':
                  await ouvrirReservations();
                  break;

                case 'clients':
                  await ouvrirClients();
                  break;

                case 'utilisateurs':
                  await ouvrirUtilisateurs();
                  break;

                case 'statistiques':
                  await ouvrirStatistiques();
                  break;

                case 'logout':
                  await deconnexion();
                  break;
              }
            },
    );
  }
}
