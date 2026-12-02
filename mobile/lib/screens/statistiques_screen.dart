
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';

import '../config/api_config.dart';
import '../services/export_service.dart';

class StatistiquesScreen extends StatefulWidget {
  final String token;

  const StatistiquesScreen({
    super.key,
    required this.token,
  });

  @override
  State<StatistiquesScreen> createState() =>
      _StatistiquesScreenState();
}

class _StatistiquesScreenState
    extends State<StatistiquesScreen> {

  static const Color bleu = Color(0xFF123B70);
  static const Color vert = Color(0xFF16A34A);
  static const Color fond = Color(0xFFF4F6FA);

  Map<String, dynamic> statistiques = {};

  bool chargement = true;
  bool exportation = false;

  String? erreur;

  DateTime? dateDebut;
  DateTime? dateFin;

  @override
  void initState() {
    super.initState();
    chargerStatistiques();
  }

  // FORMATAGE DES DATES

  String formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // CONVERSION DES NOMBRES

  double nombre(dynamic valeur) {
    return double.tryParse(valeur.toString()) ?? 0;
  }

  String montant(dynamic valeur) {
    return '${nombre(valeur).toStringAsFixed(2)} USD';
  }

  // CHARGEMENT DES STATISTIQUES LARAVEL

  Future<void> chargerStatistiques() async {
    if (!mounted || exportation) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final parametres = <String, String>{};

      if (dateDebut != null) {
        parametres['date_debut'] =
            formatDate(dateDebut!);
      }

      if (dateFin != null) {
        parametres['date_fin'] =
            formatDate(dateFin!);
      }

      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/statistiques',
      ).replace(queryParameters: parametres);

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 20));

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          statistiques = Map<String, dynamic>.from(
            jsonDecode(
              utf8.decode(response.bodyBytes),
            ),
          );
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
              'Erreur du serveur : ${response.statusCode}';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erreur =
            'Impossible de charger les statistiques.';
      });
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  // MESSAGES DE NOTIFICATION

  void afficherMessage(
    String message, {
    bool estErreur = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            estErreur ? Colors.red : vert,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // GESTION DES EXPORTATIONS

  Future<void> executerExportation(
    String type,
  ) async {
    if (exportation ||
        chargement ||
        erreur != null ||
        statistiques.isEmpty) {
      return;
    }

    setState(() {
      exportation = true;
    });

    final donnees = Map<String, dynamic>.from(
      statistiques,
    );

    try {
      switch (type) {
        case 'pdf':
          await ExportService.exporterPdf(
            donnees,
          );

          afficherMessage(
            'Exportation PDF effectuée.',
          );
          break;

        case 'excel':
          await ExportService.exporterExcel(
            donnees,
          );

          afficherMessage(
            'Exportation Excel effectuée.',
          );
          break;

        case 'imprimer':
          await ExportService.imprimerPdf(
            donnees,
          );
          break;

        case 'partager':
          await ExportService.partagerPdf(
            donnees,
          );
          break;
      }
    } catch (e) {
      afficherMessage(
        'Erreur pendant l’exportation : $e',
        estErreur: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          exportation = false;
        });
      }
    }
  }

  // BOUTON D'EXPORTATION

  Widget boutonExportation(
    String titre,
    IconData icone,
    Color couleur,
    String type,
  ) {
    return ElevatedButton.icon(
      onPressed: exportation || chargement
          ? null
          : () => executerExportation(type),

      style: ElevatedButton.styleFrom(
        backgroundColor: couleur,
        foregroundColor: Colors.white,

        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 17,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
      ),

      icon: Icon(icone),

      label: Text(
        titre,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // PANNEAU DES EXPORTATIONS

  Widget panneauExportation() {
    final periode =
        ExportService.periode(statistiques);

    return panneau(
      'Exportation des rapports',

      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Télécharger, imprimer ou partager '
            'les statistiques affichées.',
            style: TextStyle(
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Période du rapport : $periode',
            style: const TextStyle(
              color: bleu,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 18),

          if (exportation) ...[
            const LinearProgressIndicator(
              color: bleu,
            ),

            const SizedBox(height: 10),

            const Text(
              'Préparation du rapport en cours...',
              style: TextStyle(
                color: bleu,
              ),
            ),

            const SizedBox(height: 15),
          ],

          Wrap(
            spacing: 12,
            runSpacing: 12,

            children: [
              boutonExportation(
                'Exporter PDF',
                Icons.picture_as_pdf,
                const Color(0xFFB91C1C),
                'pdf',
              ),

              boutonExportation(
                'Exporter Excel',
                Icons.table_chart,
                const Color(0xFF217346),
                'excel',
              ),

              boutonExportation(
                'Imprimer',
                Icons.print,
                bleu,
                'imprimer',
              ),

              boutonExportation(
                'Partager PDF',
                Icons.share,
                const Color(0xFF475569),
                'partager',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // SELECTION DES DATES

  Future<void> choisirDate(bool debut) async {
    if (chargement || exportation) return;

    final selection = await showDatePicker(
      context: context,

      initialDate:
          (debut ? dateDebut : dateFin) ??
              DateTime.now(),

      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selection == null || !mounted) return;

    if (debut &&
        dateFin != null &&
        selection.isAfter(dateFin!)) {
      afficherMessage(
        'La date de début doit précéder '
        'la date de fin.',
        estErreur: true,
      );
      return;
    }

    if (!debut &&
        dateDebut != null &&
        selection.isBefore(dateDebut!)) {
      afficherMessage(
        'La date de fin doit suivre '
        'la date de début.',
        estErreur: true,
      );
      return;
    }

    setState(() {
      if (debut) {
        dateDebut = selection;
      } else {
        dateFin = selection;
      }
    });
  }

  // FILTRE PAR PERIODE

  Widget filtrePeriode() {
    return Card(
      elevation: 0,
      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Filtrer par période',

              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: bleu,
              ),
            ),

            const SizedBox(height: 15),

            Wrap(
              spacing: 10,
              runSpacing: 10,

              children: [
                OutlinedButton.icon(
                  onPressed: chargement || exportation
                      ? null
                      : () => choisirDate(true),

                  icon: const Icon(
                    Icons.calendar_today,
                  ),

                  label: Text(
                    dateDebut == null
                        ? 'Date de début'
                        : formatDate(dateDebut!),
                  ),
                ),

                OutlinedButton.icon(
                  onPressed: chargement || exportation
                      ? null
                      : () => choisirDate(false),

                  icon: const Icon(
                    Icons.calendar_today,
                  ),

                  label: Text(
                    dateFin == null
                        ? 'Date de fin'
                        : formatDate(dateFin!),
                  ),
                ),

                ElevatedButton.icon(
                  onPressed: chargement || exportation
                      ? null
                      : chargerStatistiques,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: bleu,
                    foregroundColor: Colors.white,
                  ),

                  icon: const Icon(Icons.search),

                  label: const Text('Appliquer'),
                ),

                TextButton.icon(
                  onPressed: chargement || exportation
                      ? null
                      : () {
                          setState(() {
                            dateDebut = null;
                            dateFin = null;
                          });

                          chargerStatistiques();
                        },

                  icon: const Icon(Icons.refresh),

                  label: const Text('Réinitialiser'),
                ),
              ],
            ),

            const SizedBox(height: 10),

            const Text(
              'Le filtre utilise la date de début '
              'des réservations. Cliquez sur Appliquer '
              'pour actualiser les résultats.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // CARTE STATISTIQUE

  Widget carteStatistique(
    String titre,
    String valeur,
    IconData icone,
    Color couleur,
  ) {
    return Card(
      elevation: 0,
      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Container(
              padding: const EdgeInsets.all(10),

              decoration: BoxDecoration(
                color: couleur.withAlpha(25),

                borderRadius:
                    BorderRadius.circular(8),
              ),

              child: Icon(
                icone,
                color: couleur,
                size: 25,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              titre,

              style: const TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 6),

            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,

              child: Text(
                valeur,

                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: couleur,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INDICATEURS GENERAUX

  Widget indicateurs(double largeur) {
    final colonnes = largeur >= 1100
        ? 4
        : largeur >= 750
            ? 3
            : largeur >= 340
                ? 2
                : 1;

    return GridView.count(
      crossAxisCount: colonnes,
      shrinkWrap: true,

      physics:
          const NeverScrollableScrollPhysics(),

      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      mainAxisExtent: 185,

      children: [
        carteStatistique(
          'Montant des locations terminées',
          montant(statistiques['montant_total']),
          Icons.payments_outlined,
          vert,
        ),

        carteStatistique(
          'Total des réservations',
          '${statistiques['total_reservations'] ?? 0}',
          Icons.calendar_month,
          bleu,
        ),

        carteStatistique(
          'Clients enregistrés',
          '${statistiques['total_clients'] ?? 0}',
          Icons.people,
          Colors.purple,
        ),

        carteStatistique(
          'Véhicules disponibles',
          '${statistiques['vehicules_disponibles'] ?? 0}',
          Icons.directions_car,
          Colors.teal,
        ),

        carteStatistique(
          'Réservations terminées',
          '${statistiques['reservations_terminees'] ?? 0}',
          Icons.check_circle_outline,
          vert,
        ),

        carteStatistique(
          'Montant des réservations confirmées',
          montant(statistiques['montant_confirme']),
          Icons.account_balance_wallet,
          Colors.orange,
        ),

        carteStatistique(
          'Montant moyen par location',
          montant(statistiques['montant_moyen']),
          Icons.bar_chart,
          bleu,
        ),

        carteStatistique(
          'Taux de réservations terminées',
          '${statistiques['taux_terminees'] ?? 0} %',
          Icons.percent,
          vert,
        ),
      ],
    );
  }

  // CONTENEUR DES GRAPHIQUES

  Widget panneau(
    String titre,
    Widget contenu,
  ) {
    return Card(
      elevation: 0,
      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              titre,

              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: bleu,
              ),
            ),

            const SizedBox(height: 20),

            contenu,
          ],
        ),
      ),
    );
  }

  // GRAPHIQUE MENSUEL

  Widget graphiqueMensuel() {
    final mois =
        statistiques['statistiques_mensuelles']
            as List? ?? [];

    double maximum = 0;

    for (final element in mois) {
      final valeur = nombre(element['montant']);

      if (valeur > maximum) {
        maximum = valeur;
      }
    }

    return panneau(
      'Évolution mensuelle des locations terminées',

      mois.isEmpty
          ? const Center(
              child: Text('Aucune donnée disponible'),
            )
          : SizedBox(
              height: 280,

              child: BarChart(
                BarChartData(
                  minY: 0,

                  maxY: maximum == 0
                      ? 100
                      : maximum * 1.25,

                  alignment:
                      BarChartAlignment.spaceAround,

                  gridData: const FlGridData(
                    show: true,
                    drawVerticalLine: false,
                  ),

                  borderData: FlBorderData(
                    show: false,
                  ),

                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                      ),
                    ),

                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                      ),
                    ),

                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                      ),
                    ),

                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        interval: 1,

                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index < 0 ||
                              index >= mois.length) {
                            return const SizedBox.shrink();
                          }

                          final libelle =
                              '${mois[index]['mois']}';

                          return Padding(
                            padding:
                                const EdgeInsets.only(
                              top: 8,
                            ),

                            child: Text(
                              libelle.length >= 2
                                  ? libelle.substring(0, 2)
                                  : libelle,

                              style: const TextStyle(
                                fontSize: 10,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  barGroups: List.generate(
                    mois.length,
                    (index) {
                      return BarChartGroupData(
                        x: index,

                        barRods: [
                          BarChartRodData(
                            toY: nombre(
                              mois[index]['montant'],
                            ),

                            color: bleu,
                            width: 12,

                            borderRadius:
                                BorderRadius.circular(3),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
    );
  }

  // GRAPHIQUE CIRCULAIRE

  Widget graphiqueReservations() {
    final statuts = [
      {
        'titre': 'En attente',
        'valeur': nombre(
          statistiques['reservations_en_attente'],
        ),
        'couleur': Colors.orange,
      },
      {
        'titre': 'Confirmées',
        'valeur': nombre(
          statistiques['reservations_confirmees'],
        ),
        'couleur': Colors.blue,
      },
      {
        'titre': 'Refusées',
        'valeur': nombre(
          statistiques['reservations_refusees'],
        ),
        'couleur': Colors.red,
      },
      {
        'titre': 'Annulées',
        'valeur': nombre(
          statistiques['reservations_annulees'],
        ),
        'couleur': Colors.grey,
      },
      {
        'titre': 'Terminées',
        'valeur': nombre(
          statistiques['reservations_terminees'],
        ),
        'couleur': vert,
      },
    ];

    final total = statuts.fold<double>(
      0,
      (somme, element) =>
          somme + (element['valeur'] as double),
    );

    return panneau(
      'Répartition des réservations',

      Column(
        children: [
          SizedBox(
            height: 220,

            child: total == 0
                ? const Center(
                    child: Text('Aucune réservation'),
                  )
                : PieChart(
                    PieChartData(
                      centerSpaceRadius: 45,
                      sectionsSpace: 2,

                      sections: statuts
                          .where(
                            (e) =>
                                (e['valeur'] as double) > 0,
                          )
                          .map((element) {
                        final valeur =
                            element['valeur'] as double;

                        return PieChartSectionData(
                          color:
                              element['couleur'] as Color,

                          value: valeur,
                          radius: 42,

                          title:
                              '${(valeur / total * 100).toStringAsFixed(0)}%',

                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),

          const SizedBox(height: 10),

          ...statuts.map((element) {
            return Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 5,
              ),

              child: Row(
                children: [
                  Container(
                    width: 13,
                    height: 13,

                    decoration: BoxDecoration(
                      color: element['couleur'] as Color,

                      borderRadius:
                          BorderRadius.circular(3),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      '${element['titre']}',
                    ),
                  ),

                  Text(
                    '${(element['valeur'] as double).toInt()}',

                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // CLASSEMENT DES VEHICULES

  Widget classementVehicules() {
    final vehicules =
        statistiques['meilleurs_vehicules']
            as List? ?? [];

    return panneau(
      'Véhicules les plus loués',

      vehicules.isEmpty
          ? const Text('Aucune location terminée')
          : Column(
              children: List.generate(
                vehicules.length,
                (index) {
                  final element = vehicules[index];

                  final vehicule =
                      element['vehicle'] ?? {};

                  return ListTile(
                    contentPadding: EdgeInsets.zero,

                    leading: CircleAvatar(
                      backgroundColor: bleu,
                      foregroundColor: Colors.white,

                      child: Text('${index + 1}'),
                    ),

                    title: Text(
                      '${vehicule['marque'] ?? ''} '
                      '${vehicule['modele'] ?? ''}',

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: Text(
                      '${element['total_reservations']} location(s)',
                    ),

                    trailing: Text(
                      montant(element['montant_total']),

                      style: const TextStyle(
                        color: vert,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  // CLASSEMENT DES CLIENTS

  Widget classementClients() {
    final clients =
        statistiques['meilleurs_clients']
            as List? ?? [];

    return panneau(
      'Classement des clients',

      clients.isEmpty
          ? const Text('Aucune location terminée')
          : Column(
              children: List.generate(
                clients.length,
                (index) {
                  final element = clients[index];

                  final client =
                      element['user'] ?? {};

                  return ListTile(
                    contentPadding: EdgeInsets.zero,

                    leading: CircleAvatar(
                      backgroundColor: bleu,
                      foregroundColor: Colors.white,

                      child: Text('${index + 1}'),
                    ),

                    title: Text(
                      '${client['name'] ?? 'Client'}',

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: Text(
                      '${element['total_reservations']} location(s)',
                    ),

                    trailing: Text(
                      montant(element['montant_total']),

                      style: const TextStyle(
                        color: vert,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  // INTERFACE PRINCIPALE

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,

      appBar: AppBar(
        backgroundColor: bleu,
        foregroundColor: Colors.white,

        title: const Text(
          'Statistiques',

          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            onPressed: chargement ||
                    exportation ||
                    erreur != null ||
                    statistiques.isEmpty
                ? null
                : () => executerExportation('pdf'),

            icon: const Icon(Icons.picture_as_pdf),

            tooltip: 'Exporter PDF',
          ),

          IconButton(
            onPressed: chargement ||
                    exportation ||
                    erreur != null ||
                    statistiques.isEmpty
                ? null
                : () => executerExportation('excel'),

            icon: const Icon(Icons.table_chart),

            tooltip: 'Exporter Excel',
          ),

          IconButton(
            onPressed: chargement || exportation
                ? null
                : chargerStatistiques,

            icon: const Icon(Icons.refresh),

            tooltip: 'Actualiser',
          ),
        ],
      ),

      body: LayoutBuilder(
        builder: (context, contraintes) {
          final largeur = contraintes.maxWidth;

          return RefreshIndicator(
            onRefresh: chargerStatistiques,

            child: SingleChildScrollView(
              physics:
                  const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Statistiques générales',

                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: bleu,
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Analyse des activités de GomaAutoRent',

                    style: TextStyle(
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 20),

                  filtrePeriode(),

                  const SizedBox(height: 15),

                  if (chargement)
                    const Padding(
                      padding: EdgeInsets.all(50),

                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )

                  else if (erreur != null)
                    Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 50,
                            color: Colors.red,
                          ),

                          const SizedBox(height: 10),

                          Text(
                            erreur!,
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 10),

                          ElevatedButton(
                            onPressed: chargerStatistiques,

                            child: const Text(
                              'Réessayer',
                            ),
                          ),
                        ],
                      ),
                    )

                  else ...[
                    // EXPORTATION PDF ET EXCEL

                    panneauExportation(),

                    const SizedBox(height: 20),

                    // INDICATEURS

                    indicateurs(largeur - 32),

                    const SizedBox(height: 20),

                    // GRAPHIQUES

                    if (largeur >= 950)
                      Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Expanded(
                            flex: 3,
                            child: graphiqueMensuel(),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            flex: 2,
                            child: graphiqueReservations(),
                          ),
                        ],
                      )
                    else ...[
                      graphiqueMensuel(),

                      const SizedBox(height: 12),

                      graphiqueReservations(),
                    ],

                    const SizedBox(height: 15),

                    // CLASSEMENTS

                    if (largeur >= 950)
                      Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Expanded(
                            child: classementVehicules(),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: classementClients(),
                          ),
                        ],
                      )
                    else ...[
                      classementVehicules(),

                      const SizedBox(height: 12),

                      classementClients(),
                    ],

                    const SizedBox(height: 15),

                    const Text(
                      'Les montants des locations terminées '
                      'ne représentent pas nécessairement '
                      'des paiements encaissés.',

                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
