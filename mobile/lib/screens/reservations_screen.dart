
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/api_config.dart';
import '../services/export_service.dart';
import 'reservation_form_screen.dart';

class ReservationsScreen extends StatefulWidget {
  final String token;

  const ReservationsScreen({
    super.key,
    required this.token,
  });

  @override
  State<ReservationsScreen> createState() =>
      _ReservationsScreenState();
}

class _ReservationsScreenState
    extends State<ReservationsScreen> {

  static const bleu = Color(0xFF123B70);

  bool chargement = true;
  bool modification = false;

  String? erreur;

  String filtre = 'toutes';

  List<dynamic> reservations = [];

  Map<String, String> get headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  @override
  void initState() {
    super.initState();
    chargerReservations();
  }

  Future<void> chargerReservations() async {
    if (!mounted) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/reservations'),
        headers: headers,
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          reservations = jsonDecode(
            utf8.decode(response.bodyBytes),
          ) as List<dynamic>;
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
          erreur = 'Impossible de charger les réservations.';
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texte),
        backgroundColor: couleur,
      ),
    );
  }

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

  String formaterDate(dynamic valeur) {
    if (valeur == null) return '-';

    final date = DateTime.tryParse(valeur.toString());

    if (date == null) return valeur.toString();

    final jour = date.day.toString().padLeft(2, '0');
    final mois = date.month.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year}';
  }

  Future<void> modifierStatut(
    dynamic id,
    String nouveauStatut,
  ) async {

    if (modification) return;

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmation'),
        content: Text(
          'Voulez-vous modifier le statut de la '
          'réservation N° $id vers : '
          '${libelleStatut(nouveauStatut)} ?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Retour'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );

    if (confirmation != true || !mounted || modification) {
      return;
    }

    setState(() {
      modification = true;
    });

    try {
      final response = await http.patch(
        Uri.parse(
          '${ApiConfig.baseUrl}/reservations/$id/statut',
        ),
        headers: headers,
        body: jsonEncode({
          'statut': nouveauStatut,
        }),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (response.statusCode == 200) {
        message(
          'Statut modifié avec succès.',
          Colors.green,
        );

        await chargerReservations();
      } else {
        message(
          data['message']?.toString() ??
              'Modification impossible.',
          Colors.red,
        );
      }
    } catch (e) {
      message(
        'Erreur de communication avec le serveur.',
        Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() {
          modification = false;
        });
      }
    }
  }

  Future<void> ouvrirFormulaire([
    Map<String, dynamic>? reservation,
  ]) async {
    final resultat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReservationFormScreen(
          token: widget.token,
          reservation: reservation,
        ),
      ),
    );

    if (resultat == true && mounted) {
      await chargerReservations();
    }
  }

  Future<void> supprimerReservation(Map<String, dynamic> reservation) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer la réservation ?'),
        content: Text('Réservation N° ${reservation['id']}'),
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

    if (confirmation != true || !mounted || modification) return;

    setState(() {
      modification = true;
    });

    try {
      final response = await http.delete(
        Uri.parse(
          '${ApiConfig.baseUrl}/reservations/${reservation['id']}',
        ),
        headers: headers,
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 204) {
        message('Réservation supprimée.', Colors.green);
        await chargerReservations();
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
    } catch (error) {
      if (mounted) {
        message('Erreur pendant la suppression : $error', Colors.red);
      }
    } finally {
      if (mounted) {
        setState(() {
          modification = false;
        });
      }
    }
  }

  Future<void> imprimerRapport() async {
    try {
      await ExportService.imprimerListeRapport(
        titre: 'Rapport des réservations',
        entetes: const [
          'N°',
          'Client',
          'Véhicule',
          'Début',
          'Fin',
          'Statut',
          'Montant USD',
        ],
        lignes: reservations.map<List<String>>((reservation) {
          final vehicle = reservation['vehicle'];
          return [
            '${reservation['id'] ?? ''}',
            '${reservation['user']?['name'] ?? ''}',
            '${vehicle?['marque'] ?? ''} ${vehicle?['modele'] ?? ''}'.trim(),
            formaterDate(reservation['date_debut']),
            formaterDate(reservation['date_fin']),
            libelleStatut(reservation['statut']?.toString() ?? ''),
            '${reservation['prix_total'] ?? '0'}',
          ];
        }).toList(),
      );
    } catch (error) {
      message('Impression impossible : $error', Colors.red);
    }
  }

  List<dynamic> get reservationsFiltrees {
    if (filtre == 'toutes') {
      return reservations;
    }

    return reservations.where(
      (reservation) => reservation['statut'] == filtre,
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9EFF6),

      appBar: AppBar(
        title: const Text('Gestion des réservations'),
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Imprimer les réservations',
            onPressed: chargement || modification ? null : imprimerRapport,
            icon: const Icon(Icons.print),
          ),
          IconButton(
            tooltip: 'Actualiser',
            onPressed: chargement || modification
                ? null
                : chargerReservations,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: chargement || modification
            ? null
            : () => ouvrirFormulaire(),
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),

      body: Column(
        children: [
          if (modification)
            const LinearProgressIndicator(),

          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<String>(
              initialValue: filtre,
              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'Filtrer les réservations',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),

              items: const [
                DropdownMenuItem(
                  value: 'toutes',
                  child: Text('Toutes les réservations'),
                ),
                DropdownMenuItem(
                  value: 'en_attente',
                  child: Text('En attente'),
                ),
                DropdownMenuItem(
                  value: 'confirmee',
                  child: Text('Confirmées'),
                ),
                DropdownMenuItem(
                  value: 'refusee',
                  child: Text('Refusées'),
                ),
                DropdownMenuItem(
                  value: 'annulee',
                  child: Text('Annulées'),
                ),
                DropdownMenuItem(
                  value: 'terminee',
                  child: Text('Terminées'),
                ),
              ],

              onChanged: (valeur) {
                if (valeur != null) {
                  setState(() {
                    filtre = valeur;
                  });
                }
              },
            ),
          ),

          Expanded(
            child: contenu(),
          ),
        ],
      ),
    );
  }

  Widget contenu() {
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
                color: Colors.red,
                size: 50,
              ),

              const SizedBox(height: 15),

              Text(
                erreur!,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 15),

              ElevatedButton(
                onPressed: chargerReservations,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    final liste = reservationsFiltrees;

    if (liste.isEmpty) {
      return const Center(
        child: Text('Aucune réservation trouvée.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: liste.length,
      itemBuilder: (context, index) {
        return carteReservation(liste[index]);
      },
    );
  }

  Widget carteReservation(dynamic reservation) {

    final user = reservation['user'];
    final vehicle = reservation['vehicle'];

    final statut =
        reservation['statut']?.toString() ?? '';

    final nomClient = user?['name'] ?? 'Client inconnu';

    final emailClient = user?['email'] ?? '-';

    final nomVehicule =
        '${vehicle?['marque'] ?? ''} '
        '${vehicle?['modele'] ?? ''}'.trim();

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 2,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.calendar_month,
                  size: 35,
                  color: bleu,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'Réservation N° ${reservation['id']}',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: bleu,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(),

            Text('Client : $nomClient'),

            Text('E-mail : $emailClient'),

            const SizedBox(height: 8),

            Text(
              'Véhicule : '
              '${nomVehicule.trim().isEmpty ? '-' : nomVehicule}',
            ),

            Text(
              'Immatriculation : '
              '${vehicle?['immatriculation'] ?? '-'}',
            ),

            const SizedBox(height: 8),

            Text(
              'Date de début : '
              '${formaterDate(reservation['date_debut'])}',
            ),

            Text(
              'Date de fin : '
              '${formaterDate(reservation['date_fin'])}',
            ),

            Text(
              'Nombre de jours : '
              '${reservation['nombre_jours'] ?? '-'}',
            ),

            const SizedBox(height: 10),

            Text(
              'Montant total : '
              '${reservation['prix_total'] ?? '-'} USD',
              style: const TextStyle(
                fontSize: 19,
                color: bleu,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              'Statut : ${libelleStatut(statut)}',
              style: TextStyle(
                color: couleurStatut(statut),
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            if (reservation['commentaire'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Commentaire : '
                  '${reservation['commentaire']}',
                ),
              ),

            const Divider(),

            Wrap(
              spacing: 8,
              runSpacing: 8,

              children: [
                if (statut == 'en_attente') ...[
                  boutonAction(
                    'Confirmer',
                    Icons.check_circle,
                    Colors.green,
                    reservation['id'],
                    'confirmee',
                  ),

                  boutonAction(
                    'Refuser',
                    Icons.cancel,
                    Colors.red,
                    reservation['id'],
                    'refusee',
                  ),
                ],

                if (statut == 'en_attente' ||
                    statut == 'confirmee')
                  boutonAction(
                    'Annuler',
                    Icons.block,
                    Colors.orange,
                    reservation['id'],
                    'annulee',
                  ),

                if (statut == 'confirmee')
                  boutonAction(
                    'Terminer',
                    Icons.task_alt,
                    Colors.blue,
                    reservation['id'],
                    'terminee',
                  ),

                if ([
                  'refusee',
                  'annulee',
                  'terminee',
                ].contains(statut))
                  const Text(
                    'Aucune autre action disponible.',
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: modification
                      ? null
                      : () => ouvrirFormulaire(
                            Map<String, dynamic>.from(reservation as Map),
                          ),
                  icon: const Icon(Icons.edit),
                  label: const Text('Modifier'),
                ),
                TextButton.icon(
                  onPressed: modification
                      ? null
                      : () => supprimerReservation(
                            Map<String, dynamic>.from(reservation as Map),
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

  Widget boutonAction(
    String titre,
    IconData icone,
    Color couleur,
    dynamic id,
    String statut,
  ) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: couleur,
        foregroundColor: Colors.white,
      ),

      onPressed: modification
          ? null
          : () => modifierStatut(id, statut),

      icon: Icon(icone),

      label: Text(titre),
    );
  }
}
