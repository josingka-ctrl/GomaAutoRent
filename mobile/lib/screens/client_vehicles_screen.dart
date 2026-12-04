
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/api_config.dart';
import '../services/photo_url.dart';

class ClientVehiclesScreen extends StatefulWidget {
  final String token;
  final bool disponiblesSeulement;
  final ValueChanged<Map<String, dynamic>> onReserver;

  const ClientVehiclesScreen({
    super.key,
    required this.token,
    required this.onReserver,
    this.disponiblesSeulement = false,
  });

  @override
  State<ClientVehiclesScreen> createState() =>
      _ClientVehiclesScreenState();
}

class _ClientVehiclesScreenState
    extends State<ClientVehiclesScreen> {
  static const bleu = Color(0xFF123B70);

  final rechercheController = TextEditingController();

  bool chargement = true;
  String? erreur;

  List<Map<String, dynamic>> vehicules = [];

  String recherche = '';
  bool disponiblesSeulement = false;

  @override
  void initState() {
    super.initState();

    disponiblesSeulement = widget.disponiblesSeulement;

    chargerVehicules();
  }

  // ==========================================
  // CHARGEMENT DES VEHICULES DEPUIS LARAVEL
  // ==========================================

  Future<void> chargerVehicules() async {
    if (!mounted) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final url = Uri.parse(
        '${ApiConfig.baseUrl}/vehicles',
      );

      debugPrint('API VEHICULES : $url');

      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));

      debugPrint(
        'CODE HTTP : ${response.statusCode}',
      );

      if (!mounted) return;

      if (response.statusCode != 200) {
        setState(() {
          erreur =
              'Erreur du serveur : HTTP ${response.statusCode}';
        });

        return;
      }

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      List<dynamic> liste;

      if (data is List) {
        liste = data;
      } else if (data is Map && data['data'] is List) {
        liste = data['data'] as List;
      } else {
        throw const FormatException(
          'Format des véhicules invalide',
        );
      }

      final resultat = liste
          .whereType<Map>()
          .map(
            (e) => Map<String, dynamic>.from(e),
          )
          .toList();

      debugPrint(
        'VEHICULES CHARGES : ${resultat.length}',
      );

      setState(() {
        vehicules = resultat;
        erreur = null;
      });
    } catch (e, stackTrace) {
      debugPrint('ERREUR VEHICULES : $e');

      debugPrintStack(
        stackTrace: stackTrace,
      );

      if (!mounted) return;

      setState(() {
        erreur = 'Erreur : $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  // ==========================================
  // RECHERCHE ET FILTRAGE
  // ==========================================

  List<Map<String, dynamic>> get vehiculesFiltres {
    return vehicules.where((vehicule) {
      final texte = [
        vehicule['marque'],
        vehicule['modele'],
        vehicule['annee'],
        vehicule['carburant'],
      ].join(' ').toLowerCase();

      final correspond = texte.contains(
        recherche.toLowerCase().trim(),
      );

      final disponible =
          vehicule['statut'] == 'disponible';

      return correspond &&
          (!disponiblesSeulement || disponible);
    }).toList();
  }

  // ==========================================
  // FORMATAGE DU PRIX
  // ==========================================

  String prix(dynamic valeur) {
    final montant = double.tryParse(
      valeur?.toString() ?? '',
    );

    return montant == null
        ? 'Prix non renseigné'
        : '${montant.toStringAsFixed(2)} USD / jour';
  }

  // ==========================================
  // IMAGE DU VEHICULE
  // ==========================================

  Widget imageVehicule(
    Map<String, dynamic> vehicule,
  ) {
    final photo = (
      vehicule['photo'] ??
      vehicule['image'] ??
      vehicule['image_url'] ??
      ''
    ).toString().trim();

    final uri = photoUri(photo);

    if (uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https')) {
      return Image.network(
        uri.toString(),
        width: double.infinity,
        height: 170,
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

  // ==========================================
  // CARTE DU VEHICULE
  // ==========================================

  Widget carteVehicule(
    Map<String, dynamic> vehicule,
  ) {
    final disponible =
        vehicule['statut'] == 'disponible';

    final nom =
        '${vehicule['marque'] ?? ''} '
        '${vehicule['modele'] ?? ''}';

    return Card(
      color: Colors.white,
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          imageVehicule(vehicule),

          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  nom.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: bleu,
                  ),
                ),

                const SizedBox(height: 8),

                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    caracteristique(
                      Icons.calendar_today,
                      '${vehicule['annee'] ?? '-'}',
                    ),

                    caracteristique(
                      Icons.people,
                      '${vehicule['places'] ?? vehicule['nombre_places'] ?? '-'} places',
                    ),

                    caracteristique(
                      Icons.local_gas_station,
                      '${vehicule['carburant'] ?? '-'}',
                    ),

                    caracteristique(
                      Icons.speed,
                      '${vehicule['kilometrage'] ?? '-'} km',
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Text(
                  prix(
                    vehicule['prix_journalier'],
                  ),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: bleu,
                  ),
                ),

                const SizedBox(height: 10),

                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: disponible
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                  child: Text(
                    disponible
                        ? 'Disponible'
                        : 'Indisponible',
                    style: TextStyle(
                      color: disponible
                          ? Colors.green.shade800
                          : Colors.red.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: bleu,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: disponible
                        ? () {
                            widget.onReserver(
                              vehicule,
                            );
                          }
                        : null,
                    icon: const Icon(
                      Icons.calendar_month,
                    ),
                    label: const Text(
                      'Réserver ce véhicule',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CARACTERISTIQUES DU VEHICULE
  // ==========================================

  Widget caracteristique(
    IconData icone,
    String valeur,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icone,
          size: 17,
          color: bleu,
        ),

        const SizedBox(width: 5),

        Text(
          valeur,
          style: const TextStyle(
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // AFFICHAGE DES ERREURS
  // ==========================================

  Widget afficherErreur() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 50,
            ),

            const SizedBox(height: 15),

            const Text(
              'Impossible de charger les véhicules',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: bleu,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              erreur ?? 'Erreur inconnue',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Serveur : ${ApiConfig.baseUrl}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: bleu,
                foregroundColor: Colors.white,
              ),
              onPressed: chargerVehicules,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    rechercheController.dispose();
    super.dispose();
  }

  // ==========================================
  // INTERFACE PRINCIPALE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final liste = vehiculesFiltres;

    return Scaffold(
      backgroundColor: const Color(0xFFE9EFF6),

      appBar: AppBar(
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        title: const Text(
          'Catalogue des véhicules',
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: chargement
                ? null
                : chargerVehicules,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: rechercheController,
                  decoration: InputDecoration(
                    labelText:
                        'Rechercher un véhicule',
                    hintText: 'Marque, modèle...',
                    prefixIcon:
                        const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: () {
                        rechercheController.clear();

                        setState(() {
                          recherche = '';
                        });
                      },
                      icon: const Icon(Icons.clear),
                    ),
                    border:
                        const OutlineInputBorder(),
                  ),
                  onChanged: (valeur) {
                    setState(() {
                      recherche = valeur;
                    });
                  },
                ),

                const SizedBox(height: 10),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: bleu,
                  title: const Text(
                    'Véhicules disponibles uniquement',
                  ),
                  value: disponiblesSeulement,
                  onChanged: (valeur) {
                    setState(() {
                      disponiblesSeulement = valeur;
                    });
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: chargement
                ? const Center(
                    child:
                        CircularProgressIndicator(
                      color: bleu,
                    ),
                  )
                : erreur != null
                    ? afficherErreur()
                    : liste.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisSize:
                                  MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.directions_car,
                                  size: 65,
                                  color: Colors.grey,
                                ),

                                SizedBox(height: 15),

                                Text(
                                  'Aucun véhicule trouvé.',
                                  style: TextStyle(
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : LayoutBuilder(
                            builder: (
                              context,
                              contraintes,
                            ) {
                              final largeur =
                                  contraintes.maxWidth;

                              final colonnes =
                                  largeur >= 1200
                                      ? 3
                                      : largeur >= 650
                                          ? 2
                                          : 1;

                              if (colonnes == 1) {
                                return RefreshIndicator(
                                  onRefresh:
                                      chargerVehicules,
                                  child: ListView.builder(
                                    padding:
                                        const EdgeInsets.all(
                                      16,
                                    ),
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    itemCount:
                                        liste.length,
                                    itemBuilder:
                                        (context, index) {
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(
                                          bottom: 15,
                                        ),
                                        child:
                                            carteVehicule(
                                          liste[index],
                                        ),
                                      );
                                    },
                                  ),
                                );
                              }

                              return RefreshIndicator(
                                onRefresh:
                                    chargerVehicules,
                                child: GridView.builder(
                                  padding:
                                      const EdgeInsets.all(
                                    16,
                                  ),
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  itemCount:
                                      liste.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount:
                                        colonnes,
                                    crossAxisSpacing: 15,
                                    mainAxisSpacing: 15,
                                    mainAxisExtent: 470,
                                  ),
                                  itemBuilder:
                                      (context, index) {
                                    return carteVehicule(
                                      liste[index],
                                    );
                                  },
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
