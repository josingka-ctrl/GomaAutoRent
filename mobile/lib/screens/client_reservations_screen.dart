
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/api_config.dart';

class ClientReservationsScreen extends StatefulWidget {
  final String token;

  const ClientReservationsScreen({
    super.key,
    required this.token,
  });

  @override
  State<ClientReservationsScreen> createState() =>
      _ClientReservationsScreenState();
}

class _ClientReservationsScreenState
    extends State<ClientReservationsScreen> {
  static const bleu = Color(0xFF123B70);

  bool chargement = true;
  String? erreur;

  String filtre = 'toutes';

  List<Map<String, dynamic>> reservations = [];

  @override
  void initState() {
    super.initState();
    chargerReservations();
  }

  // CHARGEMENT DES RESERVATIONS DEPUIS LARAVEL

  Future<void> chargerReservations() async {
    if (!mounted) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final response = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/reservations',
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
            'Format des réservations invalide.',
          );
        }

        setState(() {
          reservations = liste
              .whereType<Map>()
              .map(
                (e) => Map<String, dynamic>.from(e),
              )
              .toList();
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
              'Impossible de charger vos réservations.';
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

  // FILTRAGE DES RESERVATIONS

  List<Map<String, dynamic>> get reservationsFiltrees {
    if (filtre == 'toutes') {
      return reservations;
    }

    return reservations.where((reservation) {
      return reservation['statut'] == filtre;
    }).toList();
  }

  // COMPTER LES RESERVATIONS PAR STATUT

  int compter(String statut) {
    return reservations.where((reservation) {
      return reservation['statut'] == statut;
    }).length;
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
        return Colors.orange.shade800;

      case 'confirmee':
        return Colors.green.shade700;

      case 'refusee':
        return Colors.red.shade700;

      case 'annulee':
        return Colors.grey.shade700;

      case 'terminee':
        return Colors.blue.shade700;

      default:
        return Colors.black;
    }
  }

  // ICONES DES STATUTS

  IconData iconeStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return Icons.hourglass_top;

      case 'confirmee':
        return Icons.check_circle;

      case 'refusee':
        return Icons.cancel;

      case 'annulee':
        return Icons.block;

      case 'terminee':
        return Icons.task_alt;

      default:
        return Icons.info_outline;
    }
  }

  // DESCRIPTION DES STATUTS

  String descriptionStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return 'Votre demande est en cours de traitement.';

      case 'confirmee':
        return 'Votre réservation a été acceptée.';

      case 'refusee':
        return 'Votre réservation n’a pas été acceptée.';

      case 'annulee':
        return 'Cette réservation a été annulée.';

      case 'terminee':
        return 'Cette location est terminée.';

      default:
        return 'Statut non renseigné.';
    }
  }

  // FORMAT DES DATES

  String afficherDate(dynamic valeur) {
    if (valeur == null) return '-';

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

  // CALCUL DU NOMBRE DE JOURS

  int nombreJours(Map<String, dynamic> reservation) {
    final debut = DateTime.tryParse(
      reservation['date_debut']?.toString() ?? '',
    );

    final fin = DateTime.tryParse(
      reservation['date_fin']?.toString() ?? '',
    );

    if (debut == null || fin == null) {
      return 0;
    }

    final debutUtc = DateTime.utc(
      debut.year,
      debut.month,
      debut.day,
    );

    final finUtc = DateTime.utc(
      fin.year,
      fin.month,
      fin.day,
    );

    final jours =
        finUtc.difference(debutUtc).inDays + 1;

    return jours > 0 ? jours : 0;
  }

  // FORMAT DES MONTANTS

  String montant(dynamic valeur) {
    final prix = double.tryParse(
      valeur?.toString() ?? '',
    );

    return prix == null
        ? 'Non renseigné'
        : '${prix.toStringAsFixed(2)} USD';
  }

  // NOM DU VEHICULE

  String nomVehicule(Map<String, dynamic> reservation) {
    final vehicule = reservation['vehicle'];

    if (vehicule is! Map) {
      return 'Véhicule non renseigné';
    }

    final nom =
        '${vehicule['marque'] ?? ''} '
        '${vehicule['modele'] ?? ''}';

    return nom.trim().isEmpty
        ? 'Véhicule non renseigné'
        : nom.trim();
  }

  // CARTE DE SYNTHESE

  Widget carteSynthese(
    String titre,
    int nombre,
    IconData icone,
    Color couleur,
    String statut,
  ) {
    return Card(
      color: Colors.white,
      elevation: 2,
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: () {
          setState(() {
            filtre = statut;
          });
        },

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Icon(
              icone,
              color: couleur,
              size: 30,
            ),

            const SizedBox(height: 8),

            Text(
              '$nombre',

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

  // LIGNE D'INFORMATION

  Widget ligneInformation(
    IconData icone,
    String titre,
    String valeur,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 6,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            icone,
            size: 19,
            color: bleu,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(titre),
          ),

          Expanded(
            child: Text(
              valeur,
              textAlign: TextAlign.right,

              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // DETAILS D'UNE RESERVATION

  Future<void> afficherDetails(
    Map<String, dynamic> reservation,
  ) async {
    final statut =
        reservation['statut']?.toString() ?? '-';

    final commentaire =
        reservation['commentaire']?.toString() ?? '';

    await showDialog<void>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Réservation N° ${reservation['id']}',
          ),

          content: SizedBox(
            width: 450,

            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,

                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  const Center(
                    child: Icon(
                      Icons.directions_car,
                      color: bleu,
                      size: 65,
                    ),
                  ),

                  const SizedBox(height: 15),

                  Text(
                    nomVehicule(reservation),

                    style: const TextStyle(
                      fontSize: 22,
                      color: bleu,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  ligneInformation(
                    Icons.calendar_today,
                    'Date de début',
                    afficherDate(
                      reservation['date_debut'],
                    ),
                  ),

                  ligneInformation(
                    Icons.event,
                    'Date de fin',
                    afficherDate(
                      reservation['date_fin'],
                    ),
                  ),

                  ligneInformation(
                    Icons.schedule,
                    'Durée',
                    '${nombreJours(reservation)} jour(s)',
                  ),

                  ligneInformation(
                    Icons.payments,
                    'Montant total',
                    montant(reservation['prix_total']),
                  ),

                  ligneInformation(
                    Icons.access_time,
                    'Date de demande',
                    afficherDate(
                      reservation['created_at'],
                    ),
                  ),

                  const Divider(),

                  Text(
                    libelleStatut(statut),

                    style: TextStyle(
                      color: couleurStatut(statut),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(descriptionStatut(statut)),

                  if (commentaire.trim().isNotEmpty) ...[
                    const SizedBox(height: 20),

                    const Text(
                      'Votre commentaire',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: bleu,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(commentaire),
                  ],
                ],
              ),
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },

              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  // CARTE D'UNE RESERVATION

  Widget carteReservation(
    Map<String, dynamic> reservation,
  ) {
    final statut =
        reservation['statut']?.toString() ?? '-';

    final couleur = couleurStatut(statut);

    return Card(
      color: Colors.white,
      elevation: 2,

      margin: const EdgeInsets.only(
        bottom: 15,
      ),

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Container(
                  padding: const EdgeInsets.all(12),

                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EFF6),

                    borderRadius:
                        BorderRadius.circular(10),
                  ),

                  child: const Icon(
                    Icons.directions_car,
                    color: bleu,
                    size: 35,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        nomVehicule(reservation),

                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: bleu,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        'Réservation N° ${reservation['id']}',

                        style: const TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),

              decoration: BoxDecoration(
                color: couleur.withValues(alpha: 0.10),

                borderRadius:
                    BorderRadius.circular(20),
              ),

              child: Row(
                mainAxisSize: MainAxisSize.min,

                children: [
                  Icon(
                    iconeStatut(statut),
                    color: couleur,
                    size: 18,
                  ),

                  const SizedBox(width: 6),

                  Text(
                    libelleStatut(statut),

                    style: TextStyle(
                      color: couleur,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            const Divider(),

            ligneInformation(
              Icons.calendar_today,
              'Début',
              afficherDate(
                reservation['date_debut'],
              ),
            ),

            ligneInformation(
              Icons.event,
              'Fin',
              afficherDate(
                reservation['date_fin'],
              ),
            ),

            ligneInformation(
              Icons.schedule,
              'Durée',
              '${nombreJours(reservation)} jour(s)',
            ),

            const Divider(),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Montant total',

                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Text(
                  montant(reservation['prix_total']),

                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: bleu,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            Text(
              descriptionStatut(statut),

              style: TextStyle(
                color: couleur,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,

              child: OutlinedButton.icon(
                onPressed: () {
                  afficherDetails(reservation);
                },

                icon: const Icon(
                  Icons.visibility_outlined,
                ),

                label: const Text(
                  'Voir les détails',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INTERFACE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    final liste = reservationsFiltrees;

    return Scaffold(
      backgroundColor: const Color(0xFFE9EFF6),

      appBar: AppBar(
        backgroundColor: bleu,
        foregroundColor: Colors.white,

        title: const Text('Mes réservations'),

        actions: [
          IconButton(
            tooltip: 'Actualiser',

            onPressed: chargement
                ? null
                : chargerReservations,

            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: chargement
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : erreur != null
              ? Center(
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

                        ElevatedButton.icon(
                          onPressed: chargerReservations,

                          icon: const Icon(Icons.refresh),

                          label: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, contraintes) {
                    final colonnes =
                        contraintes.maxWidth >= 750
                            ? 4
                            : 2;

                    return RefreshIndicator(
                      onRefresh: chargerReservations,

                      child: SingleChildScrollView(
                        physics:
                            const AlwaysScrollableScrollPhysics(),

                        padding: const EdgeInsets.all(20),

                        child: Center(
                          child: Container(
                            constraints:
                                const BoxConstraints(
                              maxWidth: 1100,
                            ),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                const Text(
                                  'Historique de mes locations',

                                  style: TextStyle(
                                    fontSize: 25,
                                    color: bleu,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 8),

                                const Text(
                                  'Suivez toutes vos demandes de réservation.',

                                  style: TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                GridView.count(
                                  shrinkWrap: true,

                                  physics:
                                      const NeverScrollableScrollPhysics(),

                                  crossAxisCount: colonnes,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 125,

                                  children: [
                                    carteSynthese(
                                      'Total',
                                      reservations.length,
                                      Icons.list_alt,
                                      bleu,
                                      'toutes',
                                    ),

                                    carteSynthese(
                                      'En attente',
                                      compter('en_attente'),
                                      Icons.hourglass_top,
                                      Colors.orange,
                                      'en_attente',
                                    ),

                                    carteSynthese(
                                      'Confirmées',
                                      compter('confirmee'),
                                      Icons.check_circle,
                                      Colors.green,
                                      'confirmee',
                                    ),

                                    carteSynthese(
                                      'Terminées',
                                      compter('terminee'),
                                      Icons.task_alt,
                                      Colors.blue,
                                      'terminee',
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 25),

                                // FILTRE PAR STATUT

                                Container(
                                  padding:
                                      const EdgeInsets.all(15),

                                  decoration: BoxDecoration(
                                    color: Colors.white,

                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),

                                  child: DropdownButtonFormField<String>(
                                    initialValue: filtre,

                                    isExpanded: true,

                                    decoration:
                                        const InputDecoration(
                                      labelText:
                                          'Filtrer par statut',

                                      prefixIcon:
                                          Icon(Icons.filter_list),

                                      border:
                                          OutlineInputBorder(),
                                    ),

                                    items: const [
                                      DropdownMenuItem(
                                        value: 'toutes',
                                        child: Text(
                                          'Toutes les réservations',
                                        ),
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
                                      if (valeur == null) return;

                                      setState(() {
                                        filtre = valeur;
                                      });
                                    },
                                  ),
                                ),

                                const SizedBox(height: 20),

                                Text(
                                  '${liste.length} réservation(s)',

                                  style: const TextStyle(
                                    fontWeight:
                                        FontWeight.bold,
                                    color: bleu,
                                    fontSize: 17,
                                  ),
                                ),

                                const SizedBox(height: 15),

                                // LISTE DES RESERVATIONS

                                if (liste.isEmpty)
                                  SizedBox(
                                    width: double.infinity,

                                    child: Card(
                                      color: Colors.white,

                                      child: Padding(
                                        padding:
                                            const EdgeInsets.all(35),

                                        child: Column(
                                          children: [
                                            const Icon(
                                              Icons.event_busy,
                                              size: 65,
                                              color: Colors.grey,
                                            ),

                                            const SizedBox(
                                              height: 15,
                                            ),

                                            Text(
                                              filtre == 'toutes'
                                                  ? 'Vous n’avez encore aucune réservation.'
                                                  : 'Aucune réservation pour ce statut.',

                                              textAlign:
                                                  TextAlign.center,
                                            ),

                                            const SizedBox(
                                              height: 15,
                                            ),

                                            if (filtre != 'toutes')
                                              TextButton(
                                                onPressed: () {
                                                  setState(() {
                                                    filtre = 'toutes';
                                                  });
                                                },

                                                child: const Text(
                                                  'Voir toutes les réservations',
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  ...liste.map(carteReservation),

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
                    );
                  },
                ),
    );
  }
}
