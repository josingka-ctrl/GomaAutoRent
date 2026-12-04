
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/api_config.dart';
import '../services/photo_url.dart';

class ClientReservationScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> vehicule;

  const ClientReservationScreen({
    super.key,
    required this.token,
    required this.vehicule,
  });

  @override
  State<ClientReservationScreen> createState() =>
      _ClientReservationScreenState();
}

class _ClientReservationScreenState
    extends State<ClientReservationScreen> {
  static const bleu = Color(0xFF123B70);

  final commentaireController = TextEditingController();

  DateTime? dateDebut;
  DateTime? dateFin;

  bool chargement = false;

  // PRIX JOURNALIER

  double get prixJournalier {
    return double.tryParse(
          widget.vehicule['prix_journalier']
              ?.toString() ?? '',
        ) ??
        0;
  }

  // NOMBRE DE JOURS DE LOCATION

  int get nombreJours {
    if (dateDebut == null || dateFin == null) {
      return 0;
    }

    final debut = DateTime.utc(
      dateDebut!.year,
      dateDebut!.month,
      dateDebut!.day,
    );

    final fin = DateTime.utc(
      dateFin!.year,
      dateFin!.month,
      dateFin!.day,
    );

    return fin.difference(debut).inDays + 1;
  }

  // MONTANT TOTAL

  double get montantTotal {
    return nombreJours * prixJournalier;
  }

  // FORMAT DES DATES POUR L'AFFICHAGE

  String afficherDate(DateTime? date) {
    if (date == null) {
      return 'Sélectionner une date';
    }

    final jour =
        date.day.toString().padLeft(2, '0');

    final mois =
        date.month.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year}';
  }

  // FORMAT DES DATES POUR LARAVEL

  String dateLaravel(DateTime date) {
    final mois =
        date.month.toString().padLeft(2, '0');

    final jour =
        date.day.toString().padLeft(2, '0');

    return '${date.year}-$mois-$jour';
  }

  // SELECTION DE LA DATE DE DEBUT

  Future<void> choisirDateDebut() async {
    if (chargement) return;

    final maintenant = DateTime.now();

    final aujourdHui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );

    final selection = await showDatePicker(
      context: context,

      initialDate: dateDebut != null &&
              !dateDebut!.isBefore(aujourdHui)
          ? dateDebut!
          : aujourdHui,

      firstDate: aujourdHui,

      lastDate: DateTime(
        aujourdHui.year + 2,
        aujourdHui.month,
        aujourdHui.day,
      ),

      helpText: 'Date de début de location',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );

    if (selection == null || !mounted) return;

    setState(() {
      dateDebut = selection;

      if (dateFin != null &&
          dateFin!.isBefore(selection)) {
        dateFin = null;
      }
    });
  }

  // SELECTION DE LA DATE DE FIN

  Future<void> choisirDateFin() async {
    if (chargement) return;

    if (dateDebut == null) {
      afficherMessage(
        'Choisissez d’abord la date de début.',
        Colors.orange,
      );
      return;
    }

    final selection = await showDatePicker(
      context: context,

      initialDate: dateFin ?? dateDebut!,

      firstDate: dateDebut!,

      lastDate: DateTime(
        dateDebut!.year + 2,
        dateDebut!.month,
        dateDebut!.day,
      ),

      helpText: 'Date de fin de location',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );

    if (selection == null || !mounted) return;

    setState(() {
      dateFin = selection;
    });
  }

  // CONFIRMATION DE LA RESERVATION

  Future<void> confirmerReservation() async {
    if (chargement) return;

    if (dateDebut == null || dateFin == null) {
      afficherMessage(
        'Veuillez sélectionner les deux dates.',
        Colors.red,
      );
      return;
    }

    if (dateFin!.isBefore(dateDebut!)) {
      afficherMessage(
        'La date de fin est invalide.',
        Colors.red,
      );
      return;
    }

    if (widget.vehicule['statut'] != 'disponible') {
      afficherMessage(
        'Ce véhicule est indisponible.',
        Colors.red,
      );
      return;
    }

    if (prixJournalier <= 0 ||
        widget.vehicule['id'] == null) {
      afficherMessage(
        'Les informations du véhicule sont invalides.',
        Colors.red,
      );
      return;
    }

    FocusScope.of(context).unfocus();

    final confirmation = await showDialog<bool>(
      context: context,
      barrierDismissible: false,

      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.calendar_month,
            color: bleu,
            size: 45,
          ),

          title: const Text(
            'Confirmer la réservation',
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Text(
                '${widget.vehicule['marque'] ?? ''} '
                '${widget.vehicule['modele'] ?? ''}',

                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),

              const SizedBox(height: 15),

              Text(
                'Début : ${afficherDate(dateDebut)}',
              ),

              Text(
                'Fin : ${afficherDate(dateFin)}',
              ),

              Text(
                'Durée : $nombreJours jour(s)',
              ),

              const SizedBox(height: 15),

              Text(
                'Total estimé : '
                '${montantTotal.toStringAsFixed(2)} USD',

                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: bleu,
                  fontSize: 20,
                ),
              ),

              const SizedBox(height: 15),

              const Text(
                'Votre demande sera soumise '
                'à la validation de l’administrateur.',
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },

              child: const Text('Annuler'),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: bleu,
                foregroundColor: Colors.white,
              ),

              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },

              child: const Text('Confirmer'),
            ),
          ],
        );
      },
    );

    if (confirmation != true || !mounted) return;

    await enregistrerReservation();
  }

  // ENREGISTREMENT DANS LARAVEL

  Future<void> enregistrerReservation() async {
    if (chargement ||
        dateDebut == null ||
        dateFin == null) {
      return;
    }

    setState(() {
      chargement = true;
    });

    try {
      final response = await http.post(
        Uri.parse(
          '${ApiConfig.baseUrl}/reservations',
        ),

        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },

        body: jsonEncode({
          'vehicle_id': widget.vehicule['id'],

          'date_debut': dateLaravel(dateDebut!),

          'date_fin': dateLaravel(dateFin!),

          'commentaire':
              commentaireController.text.trim().isEmpty
                  ? null
                  : commentaireController.text.trim(),
        }),
      ).timeout(const Duration(seconds: 20));

      if (!mounted) return;

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      // RESERVATION REUSSIE

      if (response.statusCode == 201 ||
          response.statusCode == 200) {

        final reservation = data is Map
            ? data['reservation'] ?? data
            : null;

        final reference = reservation is Map
            ? reservation['id']
            : null;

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
                'Réservation envoyée',
                textAlign: TextAlign.center,
              ),

              content: Column(
                mainAxisSize: MainAxisSize.min,

                children: [
                  if (reference != null)
                    Text(
                      'Réservation N° $reference',

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: bleu,
                      ),
                    ),

                  const SizedBox(height: 12),

                  const Text(
                    'Votre demande de réservation '
                    'a été enregistrée avec succès.',

                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 15),

                  Container(
                    padding: const EdgeInsets.all(12),

                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,

                      borderRadius:
                          BorderRadius.circular(8),
                    ),

                    child: const Text(
                      'Statut : En attente de confirmation',

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'Vous pourrez consulter son évolution '
                    'dans Mes réservations.',

                    textAlign: TextAlign.center,
                  ),
                ],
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

                  child: const Text('Terminer'),
                ),
              ],
            );
          },
        );

        if (!mounted) return;

        Navigator.of(context).pop(true);
      }

      // SESSION EXPIREE

      else if (response.statusCode == 401) {
        afficherMessage(
          'Votre session a expiré. Reconnectez-vous.',
          Colors.red,
        );
      }

      // ACCES INTERDIT

      else if (response.statusCode == 403) {
        afficherMessage(
          'Vous n’êtes pas autorisé à effectuer '
          'cette réservation.',
          Colors.red,
        );
      }

      // ERREURS DE VALIDATION

      else if (response.statusCode == 422) {
        final erreurs =
            data is Map ? data['errors'] : null;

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
                ? 'Veuillez vérifier votre réservation.'
                : messages.join('\n'),

            Colors.red,
          );
        } else {
          afficherMessage(
            data is Map
                ? data['message']?.toString() ??
                    'Ce véhicule ne peut pas être réservé.'
                : 'Réservation impossible.',

            Colors.red,
          );
        }
      }

      // AUTRES ERREURS

      else {
        afficherMessage(
          data is Map
              ? data['message']?.toString() ??
                  'Impossible de confirmer la réservation.'
              : 'Impossible de confirmer la réservation.',

          Colors.red,
        );
      }
    } catch (e) {
      if (!mounted) return;

      afficherMessage(
        'Impossible de confirmer la réservation. '
        'Consultez Mes réservations avant de réessayer.',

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

  // AFFICHAGE DES MESSAGES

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
        duration: const Duration(seconds: 6),
      ),
    );
  }

  // IMAGE DU VEHICULE

  Widget imageVehicule() {
    final photo =
        (widget.vehicule['photo'] ??
                widget.vehicule['image'] ??
                widget.vehicule['image_url'] ??
                '')
            .toString()
            .trim();

    final uri = photoUri(photo);

    if (uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https')) {
      return Image.network(
        uri.toString(),

        width: double.infinity,
        height: 200,
        fit: BoxFit.cover,

        errorBuilder: (context, error, stackTrace) {
          return imageParDefaut();
        },
      );
    }

    return imageParDefaut();
  }

  Widget imageParDefaut() {
    return Container(
      width: double.infinity,
      height: 180,
      color: const Color(0xFFDCE7F4),

      child: const Icon(
        Icons.directions_car,
        size: 100,
        color: bleu,
      ),
    );
  }

  // CHAMP DE SELECTION DE DATE

  Widget champDate(
    String titre,
    DateTime? date,
    VoidCallback action,
  ) {
    return InkWell(
      onTap: chargement ? null : action,

      borderRadius: BorderRadius.circular(8),

      child: InputDecorator(
        decoration: InputDecoration(
          labelText: titre,

          prefixIcon: const Icon(
            Icons.calendar_month,
            color: bleu,
          ),

          suffixIcon: const Icon(
            Icons.arrow_drop_down,
          ),

          border: const OutlineInputBorder(),
        ),

        child: Text(
          afficherDate(date),

          style: TextStyle(
            color: date == null
                ? Colors.grey
                : Colors.black87,
          ),
        ),
      ),
    );
  }

  // LIGNE DU RECAPITULATIF

  Widget ligneMontant(
    String titre,
    String valeur,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),

      child: Row(
        children: [
          Expanded(
            child: Text(titre),
          ),

          Text(
            valeur,

            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    commentaireController.dispose();
    super.dispose();
  }

  // INTERFACE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !chargement,

      child: Scaffold(
        backgroundColor: const Color(0xFFE9EFF6),

        appBar: AppBar(
          backgroundColor: bleu,
          foregroundColor: Colors.white,

          title: const Text(
            'Réserver un véhicule',
          ),
        ),

        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),

              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 650,
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    // INFORMATIONS DU VEHICULE

                    Card(
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          imageVehicule(),

                          Padding(
                            padding:
                                const EdgeInsets.all(20),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                Text(
                                  '${widget.vehicule['marque'] ?? ''} '
                                  '${widget.vehicule['modele'] ?? ''}',

                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight:
                                        FontWeight.bold,
                                    color: bleu,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                Text(
                                  'Année : '
                                  '${widget.vehicule['annee'] ?? '-'}',
                                ),

                                Text(
                                  'Carburant : '
                                  '${widget.vehicule['carburant'] ?? '-'}',
                                ),

                                const SizedBox(height: 12),

                                Text(
                                  '${prixJournalier.toStringAsFixed(2)} USD / jour',

                                  style: const TextStyle(
                                    fontSize: 21,
                                    color: bleu,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      'Période de location',

                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: bleu,
                      ),
                    ),

                    const SizedBox(height: 15),

                    // SELECTION DES DATES

                    Card(
                      color: Colors.white,

                      child: Padding(
                        padding:
                            const EdgeInsets.all(20),

                        child: Column(
                          children: [
                            champDate(
                              'Date de début',
                              dateDebut,
                              choisirDateDebut,
                            ),

                            const SizedBox(height: 20),

                            champDate(
                              'Date de fin',
                              dateFin,
                              choisirDateFin,
                            ),

                            const SizedBox(height: 20),

                            TextField(
                              controller:
                                  commentaireController,

                              enabled: !chargement,

                              maxLines: 4,

                              decoration:
                                  const InputDecoration(
                                labelText:
                                    'Commentaire (facultatif)',

                                hintText:
                                    'Précisez vos besoins...',

                                alignLabelWithHint: true,

                                border:
                                    OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      'Récapitulatif',

                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: bleu,
                      ),
                    ),

                    const SizedBox(height: 15),

                    // CALCUL DU MONTANT

                    Card(
                      color: Colors.white,

                      child: Padding(
                        padding:
                            const EdgeInsets.all(20),

                        child: Column(
                          children: [
                            ligneMontant(
                              'Prix journalier',

                              '${prixJournalier.toStringAsFixed(2)} USD',
                            ),

                            ligneMontant(
                              'Nombre de jours',
                              '$nombreJours jour(s)',
                            ),

                            const Divider(),

                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'TOTAL ESTIMÉ',

                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight:
                                          FontWeight.bold,
                                      color: bleu,
                                    ),
                                  ),
                                ),

                                Text(
                                  '${montantTotal.toStringAsFixed(2)} USD',

                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight:
                                        FontWeight.bold,
                                    color: bleu,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),

                    Container(
                      padding: const EdgeInsets.all(15),

                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,

                        borderRadius:
                            BorderRadius.circular(8),
                      ),

                      child: const Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.orange,
                          ),

                          SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              'La disponibilité et le montant '
                              'définitif seront vérifiés par '
                              'Laravel. Votre réservation '
                              'devra être confirmée par '
                              'l’administrateur.',
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    // BOUTON DE RESERVATION

                    SizedBox(
                      width: double.infinity,
                      height: 55,

                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: bleu,
                          foregroundColor: Colors.white,
                        ),

                        onPressed: chargement ||
                                dateDebut == null ||
                                dateFin == null ||
                                prixJournalier <= 0 ||
                                widget.vehicule['statut'] !=
                                    'disponible'
                            ? null
                            : confirmerReservation,

                        icon: chargement
                            ? const SizedBox(
                                width: 22,
                                height: 22,

                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 3,
                                ),
                              )
                            : const Icon(
                                Icons.check_circle,
                              ),

                        label: Text(
                          chargement
                              ? 'Enregistrement en cours...'
                              : 'Envoyer ma réservation',

                          style: const TextStyle(
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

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
      ),
    );
  }
}
