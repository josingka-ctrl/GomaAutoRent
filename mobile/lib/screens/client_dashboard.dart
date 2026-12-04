
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/api_config.dart';
import '../services/photo_url.dart';
import '../main.dart';

import 'client_vehicles_screen.dart';
import 'client_reservation_screen.dart';
import 'client_reservations_screen.dart';
import 'client_profile_screen.dart';

class ClientDashboard extends StatefulWidget {
  final String nom;
  final String token;

  const ClientDashboard({
    super.key,
    required this.nom,
    required this.token,
  });

  @override
  State<ClientDashboard> createState() =>
      _ClientDashboardState();
}

class _ClientDashboardState
    extends State<ClientDashboard> {
  static const bleu = Color(0xFF123B70);
  static const fond = Color(0xFFE9EFF6);

  bool chargement = true;
  bool deconnexionEnCours = false;

  String? erreur;

  List<Map<String, dynamic>> vehicules = [];

  @override
  void initState() {
    super.initState();
    chargerVehicules();
  }

  // CHARGER LES VEHICULES DEPUIS LARAVEL

  Future<void> chargerVehicules() async {
    if (!mounted) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final response = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/vehicles',
        ),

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

        final liste = data is List
            ? data
            : data is Map
                ? data['data']
                : null;

        if (liste is! List) {
          throw const FormatException(
            'Format des véhicules invalide.',
          );
        }

        setState(() {
          vehicules = liste
              .whereType<Map>()
              .map(
                (e) => Map<String, dynamic>.from(e),
              )
              .where(
                (e) => e['statut'] == 'disponible',
              )
              .toList();
        });
      } else {
        setState(() {
          erreur = response.statusCode == 401
              ? 'Votre session a expiré.'
              : 'Impossible de charger les véhicules.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erreur =
            'Impossible de communiquer avec Laravel.';
      });
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  // OUVRIR LE CATALOGUE

  Future<void> ouvrirVehicules({
    bool disponiblesSeulement = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ClientVehiclesScreen(
          token: widget.token,

          disponiblesSeulement:
              disponiblesSeulement,

          onReserver: (vehicule) {
            ouvrirReservation(vehicule);
          },
        ),
      ),
    );

    if (mounted) {
      chargerVehicules();
    }
  }

  // OUVRIR LE FORMULAIRE DE RESERVATION

  Future<void> ouvrirReservation(
    Map<String, dynamic> vehicule,
  ) async {
    final resultat =
        await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) =>
            ClientReservationScreen(
          token: widget.token,
          vehicule: vehicule,
        ),
      ),
    );

    if (!mounted) return;

    if (resultat == true) {
      chargerVehicules();
    }
  }

  // OUVRIR L'HISTORIQUE

  Future<void> ouvrirMesReservations() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            ClientReservationsScreen(
          token: widget.token,
        ),
      ),
    );

    if (mounted) {
      chargerVehicules();
    }
  }

  // OUVRIR LE PROFIL

  Future<void> ouvrirProfil() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ClientProfileScreen(
          token: widget.token,
        ),
      ),
    );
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

  // DECONNEXION SECURISEE

  Future<void> deconnexion() async {
    if (deconnexionEnCours) return;

    final confirmation = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.logout,
            color: Colors.red,
            size: 45,
          ),

          title: const Text('Déconnexion'),

          content: const Text(
            'Voulez-vous vraiment vous déconnecter '
            'de votre compte GomaAutoRent ?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext)
                    .pop(false);
              },

              child: const Text('Annuler'),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),

              onPressed: () {
                Navigator.of(dialogContext)
                    .pop(true);
              },

              child: const Text('Se déconnecter'),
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
        Uri.parse(
          '${ApiConfig.baseUrl}/logout',
        ),

        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200 ||
          response.statusCode == 204 ||
          response.statusCode == 401) {
        vehicules.clear();

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => LoginPage(),
          ),

          (route) => false,
        );
      } else {
        afficherMessage(
          'La déconnexion a échoué. Réessayez.',
          Colors.red,
        );
      }
    } catch (e) {
      if (!mounted) return;

      afficherMessage(
        'Impossible de communiquer avec le serveur. '
        'Vérifiez votre connexion et réessayez.',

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

  // ELEMENT DU MENU

  Widget elementMenu(
    BuildContext menuContext,
    IconData icone,
    String titre,
    VoidCallback action, {
    bool mobile = false,
    bool actif = false,
    bool rouge = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 3,
      ),

      child: ListTile(
        selected: actif,

        selectedTileColor:
            Colors.white.withValues(alpha: 0.15),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),

        leading: Icon(
          icone,

          color: rouge
              ? Colors.red.shade200
              : Colors.white,
        ),

        title: Text(
          titre,

          style: TextStyle(
            color: rouge
                ? Colors.red.shade200
                : Colors.white,

            fontWeight: actif
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),

        onTap: deconnexionEnCours
            ? null
            : () {
                if (mobile) {
                  Navigator.of(menuContext).pop();
                }

                action();
              },
      ),
    );
  }

  // MENU LATERAL

  Widget menuLateral(
    BuildContext menuContext, {
    bool mobile = false,
  }) {
    return Container(
      color: bleu,
      width: 250,

      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,

                children: [
                  const SizedBox(height: 30),

                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,

                    child: Icon(
                      Icons.person,
                      color: bleu,
                      size: 50,
                    ),
                  ),

                  const SizedBox(height: 15),

                  Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 12,
                    ),

                    child: Text(
                      widget.nom,

                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Espace client',

                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Divider(
                    color: Colors.white24,
                  ),

                  elementMenu(
                    menuContext,
                    Icons.dashboard_outlined,
                    'Accueil',

                    () {
                      chargerVehicules();
                    },

                    mobile: mobile,
                    actif: true,
                  ),

                  elementMenu(
                    menuContext,
                    Icons.directions_car,
                    'Véhicules',

                    () {
                      ouvrirVehicules();
                    },

                    mobile: mobile,
                  ),

                  elementMenu(
                    menuContext,
                    Icons.calendar_month,
                    'Réserver',

                    () {
                      ouvrirVehicules(
                        disponiblesSeulement: true,
                      );
                    },

                    mobile: mobile,
                  ),

                  elementMenu(
                    menuContext,
                    Icons.list_alt,
                    'Mes réservations',

                    () {
                      ouvrirMesReservations();
                    },

                    mobile: mobile,
                  ),

                  elementMenu(
                    menuContext,
                    Icons.person_outline,
                    'Mon profil',

                    () {
                      ouvrirProfil();
                    },

                    mobile: mobile,
                  ),

                  const Divider(
                    color: Colors.white24,
                  ),

                  elementMenu(
                    menuContext,
                    Icons.logout,
                    'Déconnexion',

                    () {
                      deconnexion();
                    },

                    mobile: mobile,
                    rouge: true,
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.all(15),

              child: Text(
                '© 2026 GomaAutoRent',

                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // BANNIERE D'ACCUEIL

  Widget banniere() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF123B70),
            Color(0xFF2865A8),
          ],
        ),

        borderRadius: BorderRadius.circular(12),
      ),

      child: LayoutBuilder(
        builder: (context, contraintes) {
          final grand =
              contraintes.maxWidth >= 550;

          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Louez votre véhicule '
                      'en toute simplicité',

                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Choisissez votre véhicule, '
                      'sélectionnez vos dates et '
                      'envoyez votre réservation.',

                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 20),

                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: bleu,

                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                      ),

                      onPressed: () {
                        ouvrirVehicules(
                          disponiblesSeulement: true,
                        );
                      },

                      icon: const Icon(
                        Icons.calendar_month,
                      ),

                      label: const Text(
                        'Réserver maintenant',
                      ),
                    ),
                  ],
                ),
              ),

              if (grand) ...[
                const SizedBox(width: 25),

                const Icon(
                  Icons.directions_car_filled,
                  size: 130,
                  color: Colors.white,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  // CARTE DE RACCOURCI

  Widget carteRaccourci(
    String titre,
    String description,
    IconData icone,
    Color couleur,
    VoidCallback action,
  ) {
    return Card(
      color: Colors.white,
      elevation: 2,
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: action,

        child: Padding(
          padding: const EdgeInsets.all(12),

          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,

            children: [
              Container(
                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: couleur.withValues(
                    alpha: 0.10,
                  ),

                  borderRadius:
                      BorderRadius.circular(12),
                ),

                child: Icon(
                  icone,
                  size: 30,
                  color: couleur,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                titre,
                textAlign: TextAlign.center,

                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: bleu,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                description,

                textAlign: TextAlign.center,

                maxLines: 2,
                overflow: TextOverflow.ellipsis,

                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // RACCOURCIS

  Widget raccourcis(double largeur) {
    return GridView.count(
      shrinkWrap: true,

      physics:
          const NeverScrollableScrollPhysics(),

      crossAxisCount: largeur >= 850 ? 4 : 2,

      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 170,

      children: [
        carteRaccourci(
          'Véhicules',
          'Consulter le catalogue',
          Icons.directions_car,
          bleu,

          () {
            ouvrirVehicules();
          },
        ),

        carteRaccourci(
          'Réserver',
          'Nouvelle réservation',
          Icons.calendar_month,
          Colors.green,

          () {
            ouvrirVehicules(
              disponiblesSeulement: true,
            );
          },
        ),

        carteRaccourci(
          'Mes réservations',
          'Suivre mes demandes',
          Icons.list_alt,
          Colors.orange,

          () {
            ouvrirMesReservations();
          },
        ),

        carteRaccourci(
          'Mon profil',
          'Mes informations',
          Icons.person_outline,
          Colors.purple,

          () {
            ouvrirProfil();
          },
        ),
      ],
    );
  }

  // IMAGE PAR DEFAUT

  Widget imageParDefaut() {
    return Container(
      height: 170,
      width: double.infinity,

      color: const Color(0xFFDCE7F4),

      child: const Icon(
        Icons.directions_car,
        size: 90,
        color: bleu,
      ),
    );
  }

  // IMAGE DU VEHICULE

  Widget imageVehicule(
    Map<String, dynamic> vehicule,
  ) {
    final photo =
        (vehicule['photo'] ??
                vehicule['image'] ??
                vehicule['image_url'] ??
                '')
            .toString()
            .trim();

    final uri = photoUri(photo);

    if (uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https')) {
      return Image.network(
        uri.toString(),

        height: 170,
        width: double.infinity,
        fit: BoxFit.cover,

        errorBuilder: (
          context,
          error,
          stackTrace,
        ) {
          return imageParDefaut();
        },
      );
    }

    return imageParDefaut();
  }

  // CARTE DU VEHICULE

  Widget carteVehicule(
    Map<String, dynamic> vehicule,
  ) {
    final prix = double.tryParse(
          vehicule['prix_journalier']
              ?.toString() ?? '',
        ) ??
        0;

    return Card(
      color: Colors.white,
      elevation: 2,
      clipBehavior: Clip.antiAlias,

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          imageVehicule(vehicule),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(15),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    '${vehicule['marque'] ?? ''} '
                    '${vehicule['modele'] ?? ''}',

                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: bleu,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    '${vehicule['annee'] ?? '-'}'
                    ' • ${vehicule['carburant'] ?? '-'}',

                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Container(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),

                    decoration: BoxDecoration(
                      color: Colors.green.shade50,

                      borderRadius:
                          BorderRadius.circular(20),
                    ),

                    child: Text(
                      'Disponible',

                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),

                  const Spacer(),

                  Text(
                    '${prix.toStringAsFixed(2)} USD / jour',

                    style: const TextStyle(
                      color: bleu,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,

                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: bleu,
                        foregroundColor: Colors.white,
                      ),

                      onPressed: prix <= 0
                          ? null
                          : () {
                              ouvrirReservation(
                                vehicule,
                              );
                            },

                      icon: const Icon(
                        Icons.calendar_month,
                        size: 18,
                      ),

                      label: const Text('Réserver'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // VEHICULES DISPONIBLES

  Widget sectionVehicules(double largeur) {
    if (chargement) {
      return const Padding(
        padding: EdgeInsets.all(35),

        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (erreur != null) {
      return Card(
        color: Colors.white,

        child: Padding(
          padding: const EdgeInsets.all(25),

          child: Center(
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off,
                  color: Colors.red,
                  size: 45,
                ),

                const SizedBox(height: 12),

                Text(
                  erreur!,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                ElevatedButton.icon(
                  onPressed: chargerVehicules,

                  icon: const Icon(Icons.refresh),

                  label: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (vehicules.isEmpty) {
      return SizedBox(
        width: double.infinity,

        child: Card(
          color: Colors.white,

          child: Padding(
            padding: const EdgeInsets.all(30),

            child: Column(
              children: [
                const Icon(
                  Icons.no_crash,
                  size: 60,
                  color: Colors.grey,
                ),

                const SizedBox(height: 15),

                const Text(
                  'Aucun véhicule disponible '
                  'pour le moment.',

                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 15),

                OutlinedButton(
                  onPressed: chargerVehicules,

                  child: const Text('Actualiser'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final colonnes = largeur >= 950
        ? 3
        : largeur >= 550
            ? 2
            : 1;

    return GridView.count(
      shrinkWrap: true,

      physics:
          const NeverScrollableScrollPhysics(),

      crossAxisCount: colonnes,

      crossAxisSpacing: 15,
      mainAxisSpacing: 15,
      mainAxisExtent: 400,

      children: vehicules
          .take(6)
          .map(carteVehicule)
          .toList(),
    );
  }

  // CONTENU PRINCIPAL

  Widget contenuPrincipal() {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final largeur =
            contraintes.maxWidth > 40
                ? contraintes.maxWidth - 40
                : contraintes.maxWidth;

        return RefreshIndicator(
          onRefresh: chargerVehicules,

          child: SingleChildScrollView(
            physics:
                const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'Bienvenue, ${widget.nom}',

                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: bleu,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Votre espace de location '
                  'de véhicules à Goma.',

                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 15,
                  ),
                ),

                const SizedBox(height: 25),

                banniere(),

                const SizedBox(height: 25),

                const Text(
                  'Accès rapides',

                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: bleu,
                  ),
                ),

                const SizedBox(height: 15),

                raccourcis(largeur),

                const SizedBox(height: 30),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Véhicules disponibles',

                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: bleu,
                        ),
                      ),
                    ),

                    TextButton(
                      onPressed: () {
                        ouvrirVehicules(
                          disponiblesSeulement: true,
                        );
                      },

                      child: const Text('Voir tout'),
                    ),
                  ],
                ),

                if (!chargement && erreur == null)
                  Text(
                    '${vehicules.length} véhicule(s) '
                    'disponible(s)',

                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),

                const SizedBox(height: 15),

                sectionVehicules(largeur),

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
          ),
        );
      },
    );
  }

  // INTERFACE PRINCIPALE RESPONSIVE

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final ordinateur =
            contraintes.maxWidth >= 800;

        return PopScope(
          canPop: false,

          child: Scaffold(
            backgroundColor: fond,

            appBar: AppBar(
              backgroundColor: bleu,
              foregroundColor: Colors.white,

              automaticallyImplyLeading:
                  !ordinateur,

              title: const Text(
                'GomaAutoRent',

                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),

              actions: [
                IconButton(
                  tooltip: 'Actualiser',

                  onPressed: chargement ||
                          deconnexionEnCours
                      ? null
                      : chargerVehicules,

                  icon: const Icon(Icons.refresh),
                ),

                IconButton(
                  tooltip: 'Mon profil',

                  onPressed: deconnexionEnCours
                      ? null
                      : ouvrirProfil,

                  icon: const Icon(
                    Icons.account_circle_outlined,
                  ),
                ),

                IconButton(
                  tooltip: 'Déconnexion',

                  onPressed: deconnexionEnCours
                      ? null
                      : deconnexion,

                  icon: const Icon(Icons.logout),
                ),

                const SizedBox(width: 8),
              ],
            ),

            drawer: ordinateur
                ? null
                : Drawer(
                    child: Builder(
                      builder: (drawerContext) {
                        return menuLateral(
                          drawerContext,
                          mobile: true,
                        );
                      },
                    ),
                  ),

            body: Stack(
              children: [
                Row(
                  children: [
                    if (ordinateur)
                      menuLateral(context),

                    Expanded(
                      child: contenuPrincipal(),
                    ),
                  ],
                ),

                if (deconnexionEnCours)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black54,

                      child: const Center(
                        child: Card(
                          child: Padding(
                            padding:
                                EdgeInsets.all(25),

                            child: Column(
                              mainAxisSize:
                                  MainAxisSize.min,

                              children: [
                                CircularProgressIndicator(),

                                SizedBox(height: 20),

                                Text(
                                  'Déconnexion en cours...',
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
}
