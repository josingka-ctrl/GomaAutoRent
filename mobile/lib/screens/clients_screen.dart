import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../services/export_service.dart';
import '../services/photo_url.dart';
import 'client_form_screen.dart';

class ClientsScreen extends StatefulWidget {
  final String token;

  const ClientsScreen({super.key, required this.token});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  static const Color bleu = Color(0xFF123B70);

  List<dynamic> clients = [];
  bool chargement = true;
  String recherche = '';
  String erreur = '';

  @override
  void initState() {
    super.initState();
    chargerClients();
  }

  // RECUPERATION DES CLIENTS

  Future<void> chargerClients() async {
    setState(() {
      chargement = true;
      erreur = '';
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/clients'),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Accept': 'application/json',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          clients = data as List<dynamic>;
          chargement = false;
        });
      } else {
        setState(() {
          erreur = 'Impossible de charger les clients (${response.statusCode})';
          chargement = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erreur = 'Erreur de connexion : $e';
        chargement = false;
      });
    }
  }

  // RECHERCHE DES CLIENTS

  List<dynamic> get clientsFiltres {
    final mot = recherche.toLowerCase().trim();

    return clients.where((client) {
      final nom = (client['name'] ?? '').toString().toLowerCase();

      final email = (client['email'] ?? '').toString().toLowerCase();

      return nom.contains(mot) || email.contains(mot);
    }).toList();
  }

  double montant(dynamic valeur) {
    return double.tryParse(valeur.toString()) ?? 0;
  }

  double get montantTotal {
    return clients.fold<double>(
      0,
      (total, client) => total + montant(client['montant_total']),
    );
  }

  String formaterDate(dynamic valeur) {
    final date = DateTime.tryParse(valeur.toString());

    if (date == null) return '-';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // HISTORIQUE DES RESERVATIONS

  Future<void> afficherHistorique(dynamic client) async {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(client['name']?.toString() ?? 'Client'),
          content: SizedBox(
            width: 600,
            child: FutureBuilder<Map<String, dynamic>>(
              future: chargerHistorique(client['id']),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 100,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (snapshot.hasError) {
                  return Text('Erreur : ${snapshot.error}');
                }

                final data = snapshot.data ?? {};

                final reservations = data['reservations'] as List? ?? [];

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Email : ${client['email']}'),
                      const SizedBox(height: 8),
                      Text(
                        'Total des réservations : '
                        '${data['total_reservations'] ?? 0}',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Montant terminé : '
                        '${montant(data['montant_total']).toStringAsFixed(2)} USD',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const Divider(height: 30),
                      const Text(
                        'Historique des réservations',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (reservations.isEmpty)
                        const Text('Aucune réservation.'),
                      ...reservations.map((reservation) {
                        final vehicle = reservation['vehicle'];

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${vehicle?['marque'] ?? ''} '
                                  '${vehicle?['modele'] ?? 'Véhicule'}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Du ${formaterDate(reservation['date_debut'])}'
                                  ' au ${formaterDate(reservation['date_fin'])}',
                                ),
                                Text(
                                  'Montant : '
                                  '${montant(reservation['prix_total']).toStringAsFixed(2)} USD',
                                ),
                                Text(
                                  'Statut : ${libelleStatut(reservation['statut'])}',
                                  style: TextStyle(
                                    color: couleurStatut(reservation['statut']),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  Future<Map<String, dynamic>> chargerHistorique(dynamic id) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/clients/$id'),
      headers: {
        'Authorization': 'Bearer ${widget.token}',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Historique indisponible (${response.statusCode})');
  }

  Future<void> ouvrirFormulaire([Map<String, dynamic>? client]) async {
    final resultat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ClientFormScreen(
          token: widget.token,
          client: client,
        ),
      ),
    );

    if (resultat == true && mounted) {
      await chargerClients();
    }
  }

  Future<void> supprimerClient(Map<String, dynamic> client) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer le client ?'),
        content: Text(
          'Voulez-vous supprimer ${client['name']} ? '
          'Un client ayant des réservations ne peut pas être supprimé.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmation != true || !mounted) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/clients/${client['id']}'),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 204) {
        afficherMessage('Client supprimé.', Colors.green);
        await chargerClients();
      } else {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        afficherMessage(
          data is Map
              ? data['message']?.toString() ??
                  'Suppression impossible (${response.statusCode}).'
              : 'Suppression impossible (${response.statusCode}).',
          Colors.red,
        );
      }
    } catch (error) {
      if (!mounted) return;
      afficherMessage('Erreur pendant la suppression : $error', Colors.red);
    }
  }

  void afficherMessage(String texte, Color couleur) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texte), backgroundColor: couleur),
    );
  }

  Future<void> imprimerRapport() async {
    try {
      await ExportService.imprimerListeRapport(
        titre: 'Rapport des clients',
        entetes: const [
          'N°',
          'Client',
          'E-mail',
          'Réservations',
          'Terminées',
          'Montant USD',
        ],
        lignes: clients.map<List<String>>((client) {
          return [
            '${client['id'] ?? ''}',
            '${client['name'] ?? ''}',
            '${client['email'] ?? ''}',
            '${client['total_reservations'] ?? 0}',
            '${client['reservations_terminees'] ?? 0}',
            montant(client['montant_total']).toStringAsFixed(2),
          ];
        }).toList(),
      );
    } catch (error) {
      afficherMessage('Impression impossible : $error', Colors.red);
    }
  }

  String libelleStatut(dynamic statut) {
    switch (statut) {
      case 'en_attente':
        return 'En attente';
      case 'confirmee':
        return 'Confirmée';
      case 'terminee':
        return 'Terminée';
      case 'refusee':
        return 'Refusée';
      case 'annulee':
        return 'Annulée';
      default:
        return statut?.toString() ?? '-';
    }
  }

  Color couleurStatut(dynamic statut) {
    switch (statut) {
      case 'en_attente':
        return Colors.orange;
      case 'confirmee':
        return Colors.blue;
      case 'terminee':
        return Colors.green;
      case 'refusee':
      case 'annulee':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // CARTES STATISTIQUES

  Widget carteStatistique(
    String titre,
    String valeur,
    IconData icone,
    Color couleur,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icone, color: couleur, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    valeur,
                    style: TextStyle(
                      color: couleur,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget indicateur(String titre, dynamic valeur, Color couleur) {
    return Column(
      children: [
        Text(
          '${valeur ?? 0}',
          style: TextStyle(
            fontSize: 18,
            color: couleur,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(titre, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  // CARTE INDIVIDUELLE DU CLIENT

  Widget carteClient(dynamic client) {
    final nom = client['name']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: bleu,
                  backgroundImage: photoUri(client['photo']) == null
                      ? null
                      : NetworkImage(photoUri(client['photo']).toString()),
                  child: photoUri(client['photo']) == null
                      ? Text(
                          nom.isEmpty ? '?' : nom.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        client['email']?.toString() ?? '',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      Text(
                        'Inscrit le '
                        '${formaterDate(client['created_at'])}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                indicateur('Total', client['total_reservations'], bleu),
                indicateur(
                  'En attente',
                  client['reservations_en_attente'],
                  Colors.orange,
                ),
                indicateur(
                  'Confirmées',
                  client['reservations_confirmees'],
                  Colors.blue,
                ),
                indicateur(
                  'Terminées',
                  client['reservations_terminees'],
                  Colors.green,
                ),
              ],
            ),
            const Divider(height: 30),
            Text(
              'Montant des réservations terminées : '
              '${montant(client['montant_total']).toStringAsFixed(2)} USD',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bleu,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => afficherHistorique(client),
                  icon: const Icon(Icons.history),
                  label: const Text('Historique'),
                ),
                OutlinedButton.icon(
                  onPressed: () => ouvrirFormulaire(
                    Map<String, dynamic>.from(client as Map),
                  ),
                  icon: const Icon(Icons.edit),
                  label: const Text('Modifier'),
                ),
                TextButton.icon(
                  onPressed: () => supprimerClient(
                    Map<String, dynamic>.from(client as Map),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Supprimer'),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
              ],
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
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Gestion des clients'),
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: chargement ? null : imprimerRapport,
            icon: const Icon(Icons.print),
            tooltip: 'Imprimer la liste des clients',
          ),
          IconButton(
            onPressed: chargement ? null : chargerClients,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: chargement ? null : () => ouvrirFormulaire(),
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Ajouter un client'),
      ),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : erreur.isNotEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(erreur, textAlign: TextAlign.center),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: chargerClients,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: chargerClients,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Clients enregistrés',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: bleu,
                    ),
                  ),
                  const SizedBox(height: 15),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cartes = [
                        carteStatistique(
                          'Total des clients',
                          '${clients.length}',
                          Icons.people,
                          bleu,
                        ),
                        carteStatistique(
                          'Montant des réservations terminées',
                          '${montantTotal.toStringAsFixed(2)} USD',
                          Icons.attach_money,
                          Colors.green,
                        ),
                      ];

                      if (constraints.maxWidth >= 650) {
                        return Row(
                          children: cartes
                              .map((carte) => Expanded(child: carte))
                              .toList(),
                        );
                      }

                      return Column(children: cartes);
                    },
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    onChanged: (value) {
                      setState(() {
                        recherche = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Rechercher par nom ou email',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '${clientsFiltres.length} client(s)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (clientsFiltres.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(child: Text('Aucun client trouvé.')),
                    ),
                  ...clientsFiltres.map(carteClient),
                ],
              ),
            ),
    );
  }
}
