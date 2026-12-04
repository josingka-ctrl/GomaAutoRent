import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ReservationFormScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? reservation;

  const ReservationFormScreen({
    super.key,
    required this.token,
    this.reservation,
  });

  @override
  State<ReservationFormScreen> createState() =>
      _ReservationFormScreenState();
}

class _ReservationFormScreenState extends State<ReservationFormScreen> {
  final formKey = GlobalKey<FormState>();
  final commentaireController = TextEditingController();
  List<Map<String, dynamic>> clients = [];
  List<Map<String, dynamic>> vehicules = [];
  int? clientId;
  int? vehiculeId;
  DateTime? dateDebut;
  DateTime? dateFin;
  bool chargement = true;
  bool enregistrement = false;
  String? erreur;

  @override
  void initState() {
    super.initState();
    final reservation = widget.reservation;
    clientId = int.tryParse(reservation?['user_id']?.toString() ?? '');
    vehiculeId = int.tryParse(reservation?['vehicle_id']?.toString() ?? '');
    dateDebut = DateTime.tryParse(
      reservation?['date_debut']?.toString() ?? '',
    );
    dateFin = DateTime.tryParse(
      reservation?['date_fin']?.toString() ?? '',
    );
    commentaireController.text =
        reservation?['commentaire']?.toString() ?? '';
    chargerChoix();
  }

  @override
  void dispose() {
    commentaireController.dispose();
    super.dispose();
  }

  Map<String, String> get headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

  Future<void> chargerChoix() async {
    try {
      final resultats = await Future.wait([
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/clients'),
          headers: headers,
        ).timeout(const Duration(seconds: 15)),
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/vehicles'),
          headers: headers,
        ).timeout(const Duration(seconds: 15)),
      ]);

      if (!mounted) return;

      if (resultats.any((response) => response.statusCode != 200)) {
        throw Exception(
          'Chargement des clients ou des véhicules impossible.',
        );
      }

      setState(() {
        clients = (jsonDecode(utf8.decode(resultats[0].bodyBytes)) as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        vehicules = (jsonDecode(utf8.decode(resultats[1].bodyBytes)) as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .where((item) =>
                item['statut'] == 'disponible' ||
                item['id'].toString() == vehiculeId.toString())
            .toList();
        chargement = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        erreur = error.toString();
        chargement = false;
      });
    }
  }

  String dateTexte(DateTime? date) {
    if (date == null) return 'Choisir une date';
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> choisirDate(bool debut) async {
    final current = debut ? dateDebut : dateFin;
    final minimum = debut ? DateTime.now() : (dateDebut ?? DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: current ?? minimum,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;

    setState(() {
      if (debut) {
        dateDebut = selected;
        if (dateFin != null && dateFin!.isBefore(selected)) {
          dateFin = selected;
        }
      } else {
        dateFin = selected;
      }
    });
  }

  Future<void> enregistrer() async {
    if (enregistrement ||
        !formKey.currentState!.validate() ||
        clientId == null ||
        vehiculeId == null ||
        dateDebut == null ||
        dateFin == null) {
      return;
    }

    setState(() {
      enregistrement = true;
    });

    final reservation = widget.reservation;
    try {
      final response = await (reservation == null
          ? http.post(
              Uri.parse('${ApiConfig.baseUrl}/reservations'),
              headers: headers,
              body: jsonEncode(_donnees()),
            )
          : http.put(
              Uri.parse(
                '${ApiConfig.baseUrl}/reservations/${reservation['id']}',
              ),
              headers: headers,
              body: jsonEncode(_donnees()),
            )).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        Navigator.pop(context, true);
        return;
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final fieldErrors = data is Map ? data['errors'] : null;
      final message = fieldErrors is Map
          ? fieldErrors.values
              .expand((value) => value is List ? value : [value])
              .join('\n')
          : data is Map
              ? data['message']?.toString()
              : null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message ?? 'Réservation non enregistrée (${response.statusCode}).',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur pendant l’enregistrement : $error'),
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

  Map<String, dynamic> _donnees() => {
        'user_id': clientId,
        'vehicle_id': vehiculeId,
        'date_debut': dateTexte(dateDebut),
        'date_fin': dateTexte(dateFin),
        'commentaire': commentaireController.text.trim(),
      };

  @override
  Widget build(BuildContext context) {
    final editing = widget.reservation != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Modifier la réservation' : 'Ajouter une réservation'),
      ),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : erreur != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(erreur!, textAlign: TextAlign.center),
                  ),
                )
              : Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Form(
                        key: formKey,
                        child: Column(
                          children: [
                            DropdownButtonFormField<int>(
                              initialValue: clientId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Client',
                                border: OutlineInputBorder(),
                              ),
                              items: clients
                                  .map(
                                    (client) => DropdownMenuItem(
                                      value: int.parse(
                                        client['id'].toString(),
                                      ),
                                      child: Text(
                                        '${client['name']} — ${client['email']}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: enregistrement
                                  ? null
                                  : (value) => setState(() => clientId = value),
                              validator: (value) =>
                                  value == null ? 'Choisissez un client.' : null,
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<int>(
                              initialValue: vehiculeId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Véhicule',
                                border: OutlineInputBorder(),
                              ),
                              items: vehicules
                                  .map(
                                    (vehicule) => DropdownMenuItem(
                                      value: int.parse(
                                        vehicule['id'].toString(),
                                      ),
                                      child: Text(
                                        '${vehicule['marque']} ${vehicule['modele']} — '
                                        '${vehicule['immatriculation']}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: enregistrement
                                  ? null
                                  : (value) => setState(() => vehiculeId = value),
                              validator: (value) =>
                                  value == null ? 'Choisissez un véhicule.' : null,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: enregistrement
                                        ? null
                                        : () => choisirDate(true),
                                    icon: const Icon(Icons.calendar_today),
                                    label: Text('Début : ${dateTexte(dateDebut)}'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: enregistrement
                                        ? null
                                        : () => choisirDate(false),
                                    icon: const Icon(Icons.event),
                                    label: Text('Fin : ${dateTexte(dateFin)}'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: commentaireController,
                              enabled: !enregistrement,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Commentaire (facultatif)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: enregistrement ? null : enregistrer,
                                icon: enregistrement
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.save),
                                label: Text(
                                  enregistrement
                                      ? 'Enregistrement...'
                                      : 'Enregistrer',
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
