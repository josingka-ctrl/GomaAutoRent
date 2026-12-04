import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'dart:convert';

import '../config/api_config.dart';
import '../services/api_upload_service.dart';
import '../services/export_service.dart';
import '../services/photo_url.dart';

class VehiclesScreen extends StatefulWidget {
  final String token;

  const VehiclesScreen({super.key, required this.token});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  static const bleu = Color(0xFF123B70);

  List<dynamic> vehicules = [];
  bool chargement = true;
  String? erreur;

  Map<String, String> get headers => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  @override
  void initState() {
    super.initState();
    chargerVehicules();
  }

  Future<void> chargerVehicules() async {
    if (!mounted) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/vehicles'), headers: headers)
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          vehicules = jsonDecode(utf8.decode(response.bodyBytes)) as List;
        });
      } else {
        setState(() {
          erreur = 'Impossible de charger les véhicules.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erreur = 'Erreur de communication avec Laravel.';
      });
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  void message(String texte, Color couleur) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(texte), backgroundColor: couleur));
  }

  Future<void> ouvrirFormulaire([Map<String, dynamic>? vehicule]) async {
    final resultat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            VehicleFormScreen(token: widget.token, vehicule: vehicule),
      ),
    );

    if (resultat == true && mounted) {
      await chargerVehicules();
    }
  }

  Future<void> supprimerVehicule(Map<String, dynamic> vehicule) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text(
          'Voulez-vous supprimer '
          '${vehicule['marque']} ${vehicule['modele']} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmation != true || !mounted) return;

    setState(() {
      chargement = true;
    });

    try {
      final response = await http
          .delete(
            Uri.parse('${ApiConfig.baseUrl}/vehicles/${vehicule['id']}'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 204) {
        message('Véhicule supprimé avec succès.', Colors.green);
      } else {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        message(
          data is Map
              ? data['message']?.toString() ??
                    'Suppression impossible (${response.statusCode}).'
              : 'Suppression impossible (${response.statusCode}).',
          Colors.red,
        );
      }
    } catch (e) {
      message('Erreur de communication avec le serveur.', Colors.red);
    } finally {
      if (mounted) {
        await chargerVehicules();
      }
    }
  }

  Color couleurStatut(String statut) {
    switch (statut) {
      case 'disponible':
        return Colors.green;
      case 'loue':
        return Colors.orange;
      case 'maintenance':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String libelleStatut(String statut) {
    switch (statut) {
      case 'disponible':
        return 'Disponible';
      case 'loue':
        return 'Loué';
      case 'maintenance':
        return 'En maintenance';
      default:
        return statut;
    }
  }

  Future<void> imprimerRapport() async {
    try {
      await ExportService.imprimerListeRapport(
        titre: 'Rapport des véhicules',
        entetes: const [
          'N°',
          'Marque',
          'Modèle',
          'Immatriculation',
          'Année',
          'Statut',
          'Prix/jour USD',
        ],
        lignes: vehicules.map<List<String>>((item) {
          final vehicle = item as Map;
          return [
            '${vehicle['id'] ?? ''}',
            '${vehicle['marque'] ?? ''}',
            '${vehicle['modele'] ?? ''}',
            '${vehicle['immatriculation'] ?? ''}',
            '${vehicle['annee'] ?? ''}',
            libelleStatut(vehicle['statut']?.toString() ?? ''),
            '${vehicle['prix_journalier'] ?? ''}',
          ];
        }).toList(),
      );
    } catch (error) {
      message('Impression impossible : $error', Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9EFF6),

      appBar: AppBar(
        title: const Text('Gestion des véhicules'),
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Imprimer les véhicules',
            onPressed: chargement ? null : imprimerRapport,
            icon: const Icon(Icons.print),
          ),
          IconButton(
            tooltip: 'Actualiser',
            onPressed: chargement ? null : chargerVehicules,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        onPressed: chargement ? null : () => ouvrirFormulaire(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),

      body: contenu(),
    );
  }

  Widget contenu() {
    if (chargement) {
      return const Center(child: CircularProgressIndicator());
    }

    if (erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(erreur!),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: chargerVehicules,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    if (vehicules.isEmpty) {
      return const Center(child: Text('Aucun véhicule enregistré.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: vehicules.length,
      itemBuilder: (context, index) {
        final v = Map<String, dynamic>.from(vehicules[index] as Map);

        return carteVehicule(v);
      },
    );
  }

  Widget carteVehicule(Map<String, dynamic> v) {
    final statut = v['statut']?.toString() ?? '';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 15),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EFF6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: photoUri(v['photo']) == null
                      ? const Icon(Icons.directions_car, color: bleu, size: 40)
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            photoUri(v['photo']).toString(),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.directions_car,
                              color: bleu,
                              size: 40,
                            ),
                          ),
                        ),
                ),

                const SizedBox(width: 15),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${v['marque']} ${v['modele']}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: bleu,
                        ),
                      ),

                      Text(
                        'Immatriculation : '
                        '${v['immatriculation']}',
                      ),

                      Text(
                        '${v['annee']} | '
                        '${v['carburant']} | '
                        '${v['nombre_places']} places',
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            Text('Couleur : ${v['couleur']}'),
            Text('Catégorie : ${v['categorie']}'),
            Text('Kilométrage : ${v['kilometrage']} km'),

            const SizedBox(height: 10),

            Text(
              '${v['prix_journalier']} USD / jour',
              style: const TextStyle(
                fontSize: 20,
                color: bleu,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              libelleStatut(statut),
              style: TextStyle(
                color: couleurStatut(statut),
                fontWeight: FontWeight.bold,
              ),
            ),

            const Divider(),

            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              children: [
                TextButton.icon(
                  onPressed: () => ouvrirFormulaire(v),
                  icon: const Icon(Icons.edit),
                  label: const Text('Modifier'),
                ),

                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: () => supprimerVehicule(v),
                  icon: const Icon(Icons.delete),
                  label: const Text('Supprimer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class VehicleFormScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? vehicule;

  const VehicleFormScreen({super.key, required this.token, this.vehicule});

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  static const bleu = Color(0xFF123B70);

  final formKey = GlobalKey<FormState>();

  final Map<String, TextEditingController> champs = {};

  String statut = 'disponible';
  bool enregistrement = false;
  XFile? photoSelectionnee;

  final Map<String, String> libelles = {
    'marque': 'Marque',
    'modele': 'Modèle',
    'immatriculation': 'Immatriculation',
    'annee': 'Année',
    'couleur': 'Couleur',
    'categorie': 'Catégorie',
    'carburant': 'Carburant',
    'nombre_places': 'Nombre de places',
    'kilometrage': 'Kilométrage',
    'prix_journalier': 'Prix journalier (USD)',
    'photo': 'URL de la photo (facultatif)',
    'description': 'Description',
  };

  final champsEntiers = {'annee', 'nombre_places', 'kilometrage'};

  @override
  void initState() {
    super.initState();

    for (final cle in libelles.keys) {
      champs[cle] = TextEditingController(
        text: widget.vehicule?[cle]?.toString() ?? '',
      );
    }

    statut = widget.vehicule?['statut']?.toString() ?? 'disponible';
  }

  @override
  void dispose() {
    for (final controller in champs.values) {
      controller.dispose();
    }

    super.dispose();
  }

  Future<void> enregistrer() async {
    if (enregistrement) return;
    if (!formKey.currentState!.validate()) return;

    setState(() {
      enregistrement = true;
    });

    final Map<String, dynamic> data = {};

    for (final cle in champs.keys) {
      final valeur = champs[cle]!.text.trim();

      if (champsEntiers.contains(cle)) {
        data[cle] = int.parse(valeur);
      } else if (cle == 'prix_journalier') {
        data[cle] = double.parse(valeur.replaceAll(',', '.'));
      } else if (cle == 'photo' || cle == 'description') {
        data[cle] = valeur.isEmpty ? null : valeur;
      } else {
        data[cle] = valeur;
      }
    }

    data['statut'] = statut;

    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${widget.token}',
    };

    try {
      final response = await ApiUploadService.send(
        uri: Uri.parse(
          widget.vehicule == null
              ? '${ApiConfig.baseUrl}/vehicles'
              : '${ApiConfig.baseUrl}/vehicles/${widget.vehicule!['id']}',
        ),
        method: widget.vehicule == null ? 'POST' : 'PUT',
        headers: headers,
        data: data,
        image: photoSelectionnee,
      ).timeout(const Duration(seconds: 30));

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Véhicule enregistré avec succès.'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context, true);
      } else {
        String texte = 'Enregistrement impossible (${response.statusCode}).';

        try {
          final resultat = jsonDecode(utf8.decode(response.bodyBytes));

          if (resultat is Map) {
            texte = resultat['message']?.toString() ?? texte;

            final erreurs = resultat['errors'];

            if (erreurs is Map) {
              texte = erreurs.values
                  .map((e) {
                    return e is List ? e.join('\n') : e.toString();
                  })
                  .join('\n');
            }
          }
        } catch (_) {
          // Conserver le message par défaut.
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(texte), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur de communication avec Laravel.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          enregistrement = false;
        });
      }
    }
  }

  Widget champ(String cle, String libelle) {
    final numerique = champsEntiers.contains(cle) || cle == 'prix_journalier';

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: champs[cle],
        enabled: !enregistrement,
        onChanged: cle == 'photo' ? (_) => setState(() {}) : null,
        maxLines: cle == 'description' ? 3 : 1,
        keyboardType: numerique
            ? TextInputType.numberWithOptions(decimal: cle == 'prix_journalier')
            : TextInputType.text,

        decoration: InputDecoration(
          labelText: libelle,
          border: const OutlineInputBorder(),
        ),

        validator: (value) {
          final texte = value?.trim() ?? '';

          if (cle == 'photo' || cle == 'description') {
            if (cle == 'photo' && texte.length > 255) {
              return 'Maximum 255 caractères';
            }

            return null;
          }

          if (texte.isEmpty) {
            return 'Ce champ est obligatoire';
          }

          if (champsEntiers.contains(cle)) {
            final nombre = int.tryParse(texte);

            if (nombre == null) {
              return 'Saisissez un nombre entier';
            }

            if (cle == 'annee' && (nombre < 1900 || nombre > 2100)) {
              return 'Année invalide';
            }

            if (cle == 'nombre_places' && nombre < 1) {
              return 'Minimum une place';
            }

            if (cle == 'kilometrage' && nombre < 0) {
              return 'Kilométrage invalide';
            }
          } else if (cle == 'prix_journalier') {
            final prix = double.tryParse(texte.replaceAll(',', '.'));

            if (prix == null || !prix.isFinite || prix < 0) {
              return 'Prix invalide';
            }
          } else if (texte.length > 255) {
            return 'Maximum 255 caractères';
          }

          return null;
        },
      ),
    );
  }

  Future<void> choisirPhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (image != null && mounted) {
        setState(() {
          photoSelectionnee = image;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sélection de la photo impossible : $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget apercuPhoto() {
    if (photoSelectionnee != null) {
      return FutureBuilder<Uint8List>(
        future: photoSelectionnee!.readAsBytes(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          return Image.memory(snapshot.data!, height: 160, fit: BoxFit.cover);
        },
      );
    }

    final uri = photoUri(champs['photo']?.text);
    if (uri == null) return const SizedBox.shrink();

    return Image.network(
      uri.toString(),
      height: 160,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9EFF6),

      appBar: AppBar(
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        title: Text(
          widget.vehicule == null
              ? 'Ajouter un véhicule'
              : 'Modifier le véhicule',
        ),
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 650),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),

            child: Form(
              key: formKey,
              child: Column(
                children: [
                  const Icon(Icons.directions_car, size: 65, color: bleu),

                  const SizedBox(height: 20),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: apercuPhoto(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: enregistrement ? null : choisirPhoto,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Choisir une photo'),
                      ),
                      if (photoSelectionnee != null ||
                          (champs['photo']?.text.isNotEmpty ?? false))
                        TextButton.icon(
                          onPressed: enregistrement
                              ? null
                              : () {
                                  setState(() {
                                    photoSelectionnee = null;
                                    champs['photo']!.clear();
                                  });
                                },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Retirer la photo'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  ...libelles.entries.map((e) => champ(e.key, e.value)),

                  DropdownButtonFormField<String>(
                    initialValue: statut,
                    decoration: const InputDecoration(
                      labelText: 'Statut',
                      border: OutlineInputBorder(),
                    ),

                    items: const [
                      DropdownMenuItem(
                        value: 'disponible',
                        child: Text('Disponible'),
                      ),
                      DropdownMenuItem(value: 'loue', child: Text('Loué')),
                      DropdownMenuItem(
                        value: 'maintenance',
                        child: Text('En maintenance'),
                      ),
                    ],

                    onChanged: enregistrement
                        ? null
                        : (value) {
                            setState(() {
                              statut = value!;
                            });
                          },
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: bleu,
                        foregroundColor: Colors.white,
                      ),

                      onPressed: enregistrement ? null : enregistrer,

                      icon: enregistrement
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save),

                      label: Text(
                        enregistrement ? 'Enregistrement...' : 'Enregistrer',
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
