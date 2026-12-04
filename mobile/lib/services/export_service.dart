
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' as ex;
import 'package:file_saver/file_saver.dart';

class ExportService {
  static const PdfColor bleu = PdfColor.fromInt(0xFF123B70);

  // CONVERSION DES NOMBRES

  static double nombre(dynamic valeur) {
    return double.tryParse(valeur.toString()) ?? 0;
  }

  static String montant(dynamic valeur) {
    return '${nombre(valeur).toStringAsFixed(2)} USD';
  }

  // FORMATAGE DES DATES

  static String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  static String nomFichier() {
    final date = DateTime.now();

    return 'GomaAutoRent_Statistiques_'
        '${date.year}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}_'
        '${date.hour.toString().padLeft(2, '0')}'
        '${date.minute.toString().padLeft(2, '0')}'
        '${date.second.toString().padLeft(2, '0')}';
  }

  // PERIODE DU RAPPORT

  static String periode(
    Map<String, dynamic> statistiques,
  ) {
    final p = statistiques['periode'];

    final debut = p?['date_debut'];
    final fin = p?['date_fin'];

    if (debut == null && fin == null) {
      return 'Toutes les périodes';
    }

    if (debut == null) {
      return 'Jusqu’au $fin';
    }

    if (fin == null) {
      return 'À partir du $debut';
    }

    return 'Du $debut au $fin';
  }

  // TITRE DES SECTIONS PDF

  static pw.Widget titreSection(String titre) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(
        top: 20,
        bottom: 10,
      ),
      padding: const pw.EdgeInsets.all(8),
      color: bleu,
      width: double.infinity,
      child: pw.Text(
        titre,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  // TABLEAU PDF

  static pw.Widget tableau(
    List<String> entetes,
    List<List<String>> lignes,
  ) {
    return pw.TableHelper.fromTextArray(
      headers: entetes,
      data: lignes,
      headerDecoration: const pw.BoxDecoration(
        color: bleu,
      ),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
        fontSize: 10,
      ),
      cellStyle: const pw.TextStyle(
        fontSize: 10,
      ),
      cellPadding: const pw.EdgeInsets.all(7),
      oddRowDecoration: const pw.BoxDecoration(
        color: PdfColors.grey100,
      ),
      border: pw.TableBorder.all(
        color: PdfColors.grey300,
        width: 0.5,
      ),
    );
  }

  // GENERATION DU DOCUMENT PDF

  static Future<Uint8List> genererPdf(
    Map<String, dynamic> statistiques,
  ) async {
    final pdf = pw.Document();

    final police = await PdfGoogleFonts.nunitoRegular();
    final policeGras = await PdfGoogleFonts.nunitoBold();

    final mois =
        statistiques['statistiques_mensuelles']
            as List? ?? [];

    final vehicules =
        statistiques['meilleurs_vehicules']
            as List? ?? [];

    final clients =
        statistiques['meilleurs_clients']
            as List? ?? [];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,

        margin: const pw.EdgeInsets.all(35),

        theme: pw.ThemeData.withFont(
          base: police,
          bold: policeGras,
        ),

        // EN-TETE

        header: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.only(
              bottom: 12,
            ),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(
                  color: bleu,
                  width: 2,
                ),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment:
                  pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment:
                      pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'GOMAAUTORENT',
                      style: pw.TextStyle(
                        fontSize: 24,
                        color: bleu,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Service de location de véhicules',
                      style: const pw.TextStyle(
                        fontSize: 10,
                      ),
                    ),
                    pw.Text(
                      'Goma - République démocratique du Congo',
                      style: const pw.TextStyle(
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  formatDate(DateTime.now()),
                  style: const pw.TextStyle(
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          );
        },

        // PIED DE PAGE

        footer: (context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(
              top: 15,
            ),
            padding: const pw.EdgeInsets.only(
              top: 8,
            ),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(
                  color: PdfColors.grey400,
                ),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment:
                  pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'GomaAutoRent - Rapport administratif',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Text(
                  'Page ${context.pageNumber}'
                  ' / ${context.pagesCount}',
                  style: const pw.TextStyle(
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          );
        },

        // CONTENU DU RAPPORT

        build: (context) => [

          pw.SizedBox(height: 20),

          pw.Center(
            child: pw.Text(
              'RAPPORT STATISTIQUE',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: bleu,
              ),
            ),
          ),

          pw.SizedBox(height: 10),

          pw.Center(
            child: pw.Text(
              'Période : ${periode(statistiques)}',
              style: const pw.TextStyle(
                fontSize: 11,
              ),
            ),
          ),

          // INDICATEURS GENERAUX

          titreSection('1. INDICATEURS GÉNÉRAUX'),

          tableau(
            ['Indicateur', 'Valeur'],
            [
              [
                'Total des véhicules',
                '${statistiques['total_vehicules'] ?? 0}',
              ],
              [
                'Véhicules disponibles',
                '${statistiques['vehicules_disponibles'] ?? 0}',
              ],
              [
                'Clients enregistrés',
                '${statistiques['total_clients'] ?? 0}',
              ],
              [
                'Clients actifs',
                '${statistiques['clients_actifs'] ?? 0}',
              ],
              [
                'Total des réservations',
                '${statistiques['total_reservations'] ?? 0}',
              ],
              [
                'Montant des locations terminées',
                montant(statistiques['montant_total']),
              ],
              [
                'Montant des réservations confirmées',
                montant(statistiques['montant_confirme']),
              ],
              [
                'Montant moyen par location',
                montant(statistiques['montant_moyen']),
              ],
              [
                'Taux de réservations terminées',
                '${statistiques['taux_terminees'] ?? 0} %',
              ],
            ],
          ),

          // SITUATION DES RESERVATIONS

          titreSection('2. SITUATION DES RÉSERVATIONS'),

          tableau(
            ['Statut', 'Nombre'],
            [
              [
                'En attente',
                '${statistiques['reservations_en_attente'] ?? 0}',
              ],
              [
                'Confirmées',
                '${statistiques['reservations_confirmees'] ?? 0}',
              ],
              [
                'Refusées',
                '${statistiques['reservations_refusees'] ?? 0}',
              ],
              [
                'Annulées',
                '${statistiques['reservations_annulees'] ?? 0}',
              ],
              [
                'Terminées',
                '${statistiques['reservations_terminees'] ?? 0}',
              ],
            ],
          ),

          // STATISTIQUES MENSUELLES

          titreSection('3. STATISTIQUES MENSUELLES'),

          tableau(
            [
              'Mois',
              'Réservations',
              'Terminées',
              'Montant',
            ],
            mois.map<List<String>>((element) {
              return [
                '${element['libelle'] ?? element['mois']}',
                '${element['reservations'] ?? 0}',
                '${element['terminees'] ?? 0}',
                montant(element['montant']),
              ];
            }).toList(),
          ),

          // CLASSEMENT DES VEHICULES

          titreSection('4. VÉHICULES LES PLUS LOUÉS'),

          if (vehicules.isEmpty)
            pw.Text('Aucune location terminée.')
          else
            tableau(
              [
                'N°',
                'Véhicule',
                'Locations',
                'Montant',
              ],
              List.generate(
                vehicules.length,
                (index) {
                  final element = vehicules[index];
                  final v = element['vehicle'] ?? {};

                  return [
                    '${index + 1}',
                    '${v['marque'] ?? ''} '
                        '${v['modele'] ?? ''}',
                    '${element['total_reservations'] ?? 0}',
                    montant(element['montant_total']),
                  ];
                },
              ),
            ),

          // CLASSEMENT DES CLIENTS

          titreSection('5. CLASSEMENT DES CLIENTS'),

          if (clients.isEmpty)
            pw.Text('Aucune location terminée.')
          else
            tableau(
              [
                'N°',
                'Client',
                'Locations',
                'Montant',
              ],
              List.generate(
                clients.length,
                (index) {
                  final element = clients[index];
                  final client = element['user'] ?? {};

                  return [
                    '${index + 1}',
                    '${client['name'] ?? 'Client'}',
                    '${element['total_reservations'] ?? 0}',
                    montant(element['montant_total']),
                  ];
                },
              ),
            ),

          pw.SizedBox(height: 20),

          pw.Text(
            'Note : les montants des locations terminées '
            'ne représentent pas nécessairement '
            'des paiements encaissés. Les périodes '
            'sont déterminées selon la date de début '
            'des réservations.',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey700,
            ),
          ),

          pw.SizedBox(height: 25),

          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Fait à Goma, le '
              '${formatDate(DateTime.now())}\n\n'
              'L’Administration',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static Future<Uint8List> genererPdfListe({
    required String titre,
    required List<String> entetes,
    required List<List<String>> lignes,
  }) async {
    final pdf = pw.Document();
    final police = await PdfGoogleFonts.nunitoRegular();
    final policeGras = await PdfGoogleFonts.nunitoBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(35),
        theme: pw.ThemeData.withFont(base: police, bold: policeGras),
        header: (_) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: bleu, width: 2),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'GOMAAUTORENT',
                style: pw.TextStyle(
                  color: bleu,
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(formatDate(DateTime.now())),
            ],
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ),
        build: (_) => [
          pw.SizedBox(height: 18),
          pw.Text(
            titre.toUpperCase(),
            style: pw.TextStyle(
              color: bleu,
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 16),
          if (lignes.isEmpty)
            pw.Text('Aucune donnée à imprimer.')
          else
            tableau(entetes, lignes),
        ],
      ),
    );

    return pdf.save();
  }

  static Future<void> imprimerListeRapport({
    required String titre,
    required List<String> entetes,
    required List<List<String>> lignes,
  }) async {
    final bytes = await genererPdfListe(
      titre: titre,
      entetes: entetes,
      lignes: lignes,
    );
    final nom = titre
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');

    await Printing.layoutPdf(
      name: '${nomFichier()}_$nom.pdf',
      onLayout: (_) async => bytes,
    );
  }

  // TELECHARGEMENT DU PDF

  static Future<void> exporterPdf(
    Map<String, dynamic> statistiques,
  ) async {
    final bytes = await genererPdf(statistiques);

    await FileSaver.instance.saveFile(
      name: nomFichier(),
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  // IMPRESSION DU PDF

  static Future<void> imprimerPdf(
    Map<String, dynamic> statistiques,
  ) async {
    final bytes = await genererPdf(statistiques);

    await Printing.layoutPdf(
      name: '${nomFichier()}.pdf',
      onLayout: (format) async => bytes,
    );
  }

  // PARTAGE DU PDF

  static Future<void> partagerPdf(
    Map<String, dynamic> statistiques,
  ) async {
    final bytes = await genererPdf(statistiques);

    await Printing.sharePdf(
      bytes: bytes,
      filename: '${nomFichier()}.pdf',
    );
  }

  // CONVERSION DES CELLULES EXCEL

  static ex.CellValue cellule(dynamic valeur) {
    if (valeur is int) {
      return ex.IntCellValue(valeur);
    }

    if (valeur is double) {
      return ex.DoubleCellValue(valeur);
    }

    return ex.TextCellValue(
      valeur?.toString() ?? '',
    );
  }

  // AJOUT D'UNE LIGNE EXCEL

  static void ajouterLigne(
    ex.Sheet feuille,
    List<dynamic> valeurs,
  ) {
    feuille.appendRow(
      valeurs.map<ex.CellValue?>(
        (valeur) => cellule(valeur),
      ).toList(),
    );
  }

  // STYLE DES EN-TETES EXCEL

  static void styleEntete(
    ex.Sheet feuille,
    int colonnes,
  ) {
    for (int i = 0; i < colonnes; i++) {
      final c = feuille.cell(
        ex.CellIndex.indexByColumnRow(
          columnIndex: i,
          rowIndex: 0,
        ),
      );

      c.cellStyle = ex.CellStyle(
        bold: true,
        fontColorHex:
            ex.ExcelColor.fromHexString('#FFFFFF'),
        backgroundColorHex:
            ex.ExcelColor.fromHexString('#123B70'),
      );
    }
  }

  // GENERATION DU FICHIER EXCEL

  static Future<Uint8List> genererExcel(
    Map<String, dynamic> statistiques,
  ) async {
    final excel = ex.Excel.createExcel();

    excel.rename('Sheet1', 'Synthèse');

    // FEUILLE 1 : SYNTHESE

    final synthese = excel['Synthèse'];

    ajouterLigne(
      synthese,
      ['INDICATEUR', 'VALEUR'],
    );

    ajouterLigne(
      synthese,
      ['Entreprise', 'GomaAutoRent'],
    );

    ajouterLigne(
      synthese,
      ['Période', periode(statistiques)],
    );

    ajouterLigne(
      synthese,
      ['Date du rapport', formatDate(DateTime.now())],
    );

    ajouterLigne(
      synthese,
      ['Devise', 'USD'],
    );

    ajouterLigne(
      synthese,
      [
        'Total des véhicules',
        nombre(statistiques['total_vehicules']).toInt(),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Véhicules disponibles',
        nombre(
          statistiques['vehicules_disponibles'],
        ).toInt(),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Clients enregistrés',
        nombre(statistiques['total_clients']).toInt(),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Clients actifs',
        nombre(statistiques['clients_actifs']).toInt(),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Total des réservations',
        nombre(
          statistiques['total_reservations'],
        ).toInt(),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Montant des locations terminées (USD)',
        nombre(statistiques['montant_total']),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Montant confirmé (USD)',
        nombre(statistiques['montant_confirme']),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Montant moyen (USD)',
        nombre(statistiques['montant_moyen']),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Taux de réservations terminées (%)',
        nombre(statistiques['taux_terminees']),
      ],
    );

    ajouterLigne(
      synthese,
      [
        'Note',
        'Les montants ne sont pas nécessairement encaissés.',
      ],
    );

    styleEntete(synthese, 2);

    synthese.setColumnWidth(0, 48);
    synthese.setColumnWidth(1, 65);

    // FEUILLE 2 : RESERVATIONS

    final reservations = excel['Réservations'];

    ajouterLigne(
      reservations,
      ['STATUT', 'NOMBRE'],
    );

    final statuts = {
      'En attente': 'reservations_en_attente',
      'Confirmées': 'reservations_confirmees',
      'Refusées': 'reservations_refusees',
      'Annulées': 'reservations_annulees',
      'Terminées': 'reservations_terminees',
    };

    statuts.forEach((titre, cle) {
      ajouterLigne(
        reservations,
        [
          titre,
          nombre(statistiques[cle]).toInt(),
        ],
      );
    });

    styleEntete(reservations, 2);

    reservations.setColumnWidth(0, 30);
    reservations.setColumnWidth(1, 20);

    // FEUILLE 3 : STATISTIQUES MENSUELLES

    final mensuelles = excel['Statistiques mensuelles'];

    ajouterLigne(
      mensuelles,
      [
        'MOIS',
        'RÉSERVATIONS',
        'TERMINÉES',
        'MONTANT USD',
      ],
    );

    final mois =
        statistiques['statistiques_mensuelles']
            as List? ?? [];

    for (final element in mois) {
      ajouterLigne(
        mensuelles,
        [
          element['libelle'] ?? element['mois'],
          nombre(element['reservations']).toInt(),
          nombre(element['terminees']).toInt(),
          nombre(element['montant']),
        ],
      );
    }

    styleEntete(mensuelles, 4);

    for (int i = 0; i < 4; i++) {
      mensuelles.setColumnWidth(i, 24);
    }

    // FEUILLE 4 : VEHICULES

    final vehicules = excel['Véhicules'];

    ajouterLigne(
      vehicules,
      [
        'N°',
        'MARQUE',
        'MODÈLE',
        'LOCATIONS',
        'MONTANT USD',
      ],
    );

    final listeVehicules =
        statistiques['meilleurs_vehicules']
            as List? ?? [];

    for (int i = 0; i < listeVehicules.length; i++) {
      final element = listeVehicules[i];
      final v = element['vehicle'] ?? {};

      ajouterLigne(
        vehicules,
        [
          i + 1,
          v['marque'] ?? '',
          v['modele'] ?? '',
          nombre(element['total_reservations']).toInt(),
          nombre(element['montant_total']),
        ],
      );
    }

    styleEntete(vehicules, 5);

    vehicules.setColumnWidth(0, 10);
    vehicules.setColumnWidth(1, 25);
    vehicules.setColumnWidth(2, 35);
    vehicules.setColumnWidth(3, 20);
    vehicules.setColumnWidth(4, 25);

    // FEUILLE 5 : CLIENTS

    final clients = excel['Clients'];

    ajouterLigne(
      clients,
      [
        'N°',
        'CLIENT',
        'EMAIL',
        'LOCATIONS',
        'MONTANT USD',
      ],
    );

    final listeClients =
        statistiques['meilleurs_clients']
            as List? ?? [];

    for (int i = 0; i < listeClients.length; i++) {
      final element = listeClients[i];
      final client = element['user'] ?? {};

      ajouterLigne(
        clients,
        [
          i + 1,
          client['name'] ?? 'Client',
          client['email'] ?? '',
          nombre(element['total_reservations']).toInt(),
          nombre(element['montant_total']),
        ],
      );
    }

    styleEntete(clients, 5);

    clients.setColumnWidth(0, 10);
    clients.setColumnWidth(1, 35);
    clients.setColumnWidth(2, 40);
    clients.setColumnWidth(3, 20);
    clients.setColumnWidth(4, 25);

    // ENCODAGE DU FICHIER

    final bytes = excel.encode();

    if (bytes == null) {
      throw Exception(
        'Impossible de générer le fichier Excel.',
      );
    }

    return Uint8List.fromList(bytes);
  }

  // TELECHARGEMENT DU FICHIER EXCEL

  static Future<void> exporterExcel(
    Map<String, dynamic> statistiques,
  ) async {
    final bytes = await genererExcel(statistiques);

    await FileSaver.instance.saveFile(
      name: nomFichier(),
      bytes: bytes,
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }
}
