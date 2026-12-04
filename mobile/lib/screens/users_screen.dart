import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../services/api_upload_service.dart';
import '../services/export_service.dart';
import '../services/photo_url.dart';

class UsersScreen extends StatefulWidget {
  final String token;

  const UsersScreen({super.key, required this.token});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  static const bleu = Color(0xFF123B70);

  List<Map<String, dynamic>> utilisateurs = [];
  bool chargement = true;
  String recherche = '';
  String? erreur;

  Map<String, String> get headers => {
    'Accept': 'application/json',
    'Authorization': 'Bearer ${widget.token}',
  };

  @override
  void initState() {
    super.initState();
    chargerUtilisateurs();
  }

  Future<void> chargerUtilisateurs() async {
    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/users'), headers: headers)
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode != 200) {
        throw Exception('Erreur serveur (${response.statusCode}).');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes)) as List;
      setState(() {
        utilisateurs = data
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        erreur = 'Chargement des utilisateurs impossible : $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          chargement = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get utilisateursFiltres {
    final mot = recherche.toLowerCase().trim();
    return utilisateurs.where((user) {
      return '${user['name']} ${user['email']} ${user['role']}'
          .toLowerCase()
          .contains(mot);
    }).toList();
  }

  String libelleRole(dynamic role) {
    switch (role) {
      case 'admin':
        return 'Administrateur';
      case 'agent':
        return 'Agent';
      case 'client':
        return 'Client';
      default:
        return role?.toString() ?? '-';
    }
  }

  Future<void> ouvrirFormulaire([Map<String, dynamic>? user]) async {
    final resultat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => UserFormScreen(token: widget.token, utilisateur: user),
      ),
    );
    if (resultat == true && mounted) {
      await chargerUtilisateurs();
    }
  }

  Future<void> supprimerUtilisateur(Map<String, dynamic> user) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cet utilisateur ?'),
        content: Text('${user['name']} (${user['email']})'),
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
      final response = await http
          .delete(
            Uri.parse('${ApiConfig.baseUrl}/users/${user['id']}'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;

      if (response.statusCode == 204) {
        message('Utilisateur supprimé.', Colors.green);
        await chargerUtilisateurs();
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
    }
  }

  Future<void> imprimerRapport() async {
    try {
      await ExportService.imprimerListeRapport(
        titre: 'Rapport des utilisateurs',
        entetes: const ['N°', 'Nom', 'E-mail', 'Rôle', 'Inscription'],
        lignes: utilisateurs.map<List<String>>((user) {
          final createdAt = DateTime.tryParse(
            user['created_at']?.toString() ?? '',
          );
          return [
            '${user['id'] ?? ''}',
            '${user['name'] ?? ''}',
            '${user['email'] ?? ''}',
            libelleRole(user['role']),
            createdAt == null
                ? '-'
                : '${createdAt.day.toString().padLeft(2, '0')}/'
                      '${createdAt.month.toString().padLeft(2, '0')}/'
                      '${createdAt.year}',
          ];
        }).toList(),
      );
    } catch (error) {
      message('Impression impossible : $error', Colors.red);
    }
  }

  void message(String texte, Color couleur) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(texte), backgroundColor: couleur));
  }

  Widget carteUtilisateur(Map<String, dynamic> user) {
    final uri = photoUri(user['photo']);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: bleu,
          backgroundImage: uri == null ? null : NetworkImage(uri.toString()),
          child: uri == null
              ? Text(
                  (user['name']?.toString().isNotEmpty ?? false)
                      ? user['name'].toString()[0].toUpperCase()
                      : '?',
                  style: const TextStyle(color: Colors.white),
                )
              : null,
        ),
        title: Text(
          user['name']?.toString() ?? '',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${user['email'] ?? ''}\n${libelleRole(user['role'])}'),
        isThreeLine: true,
        trailing: Wrap(
          spacing: 4,
          children: [
            IconButton(
              tooltip: 'Modifier',
              onPressed: () => ouvrirFormulaire(user),
              icon: const Icon(Icons.edit),
            ),
            IconButton(
              tooltip: 'Supprimer',
              onPressed: () => supprimerUtilisateur(user),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Gestion des utilisateurs'),
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Imprimer les utilisateurs',
            onPressed: chargement ? null : imprimerRapport,
            icon: const Icon(Icons.print),
          ),
          IconButton(
            tooltip: 'Actualiser',
            onPressed: chargement ? null : chargerUtilisateurs,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: chargement ? null : () => ouvrirFormulaire(),
        backgroundColor: bleu,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Ajouter un utilisateur'),
      ),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : erreur != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(erreur!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: chargerUtilisateurs,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: chargerUtilisateurs,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    onChanged: (value) => setState(() => recherche = value),
                    decoration: const InputDecoration(
                      labelText: 'Rechercher nom, e-mail ou rôle',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${utilisateursFiltres.length} utilisateur(s)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (utilisateursFiltres.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(child: Text('Aucun utilisateur trouvé.')),
                    ),
                  ...utilisateursFiltres.map(carteUtilisateur),
                ],
              ),
            ),
    );
  }
}

class UserFormScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? utilisateur;

  const UserFormScreen({super.key, required this.token, this.utilisateur});

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final formKey = GlobalKey<FormState>();
  final nomController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  String role = 'client';
  XFile? photoSelectionnee;
  bool retirerPhoto = false;
  bool enregistrement = false;

  @override
  void initState() {
    super.initState();
    nomController.text = widget.utilisateur?['name']?.toString() ?? '';
    emailController.text = widget.utilisateur?['email']?.toString() ?? '';
    role = widget.utilisateur?['role']?.toString() ?? 'client';
  }

  @override
  void dispose() {
    nomController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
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
          retirerPhoto = false;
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

  Future<void> enregistrer() async {
    if (enregistrement || !formKey.currentState!.validate()) return;
    setState(() => enregistrement = true);

    final user = widget.utilisateur;
    final data = <String, dynamic>{
      'name': nomController.text.trim(),
      'email': emailController.text.trim(),
      'role': role,
      'photo': retirerPhoto ? null : user?['photo'],
    };
    if (passwordController.text.isNotEmpty) {
      data['password'] = passwordController.text;
    } else if (user == null) {
      data['password'] = '';
    }

    try {
      final response = await ApiUploadService.send(
        uri: Uri.parse(
          user == null
              ? '${ApiConfig.baseUrl}/users'
              : '${ApiConfig.baseUrl}/users/${user['id']}',
        ),
        method: user == null ? 'POST' : 'PUT',
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        data: data,
        image: photoSelectionnee,
      ).timeout(const Duration(seconds: 30));

      if (!mounted) return;
      if (response.statusCode == 200 || response.statusCode == 201) {
        Navigator.pop(context, true);
        return;
      }

      final result = jsonDecode(utf8.decode(response.bodyBytes));
      final errors = result is Map ? result['errors'] : null;
      final text = errors is Map
          ? errors.values
                .expand((value) => value is List ? value : [value])
                .join('\n')
          : result is Map
          ? result['message']?.toString()
          : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(text ?? 'Enregistrement impossible.'),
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
      if (mounted) setState(() => enregistrement = false);
    }
  }

  Widget photo() {
    if (photoSelectionnee != null) {
      return FutureBuilder<Uint8List>(
        future: photoSelectionnee!.readAsBytes(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return ClipOval(
            child: Image.memory(
              snapshot.data!,
              width: 100,
              height: 100,
              fit: BoxFit.cover,
            ),
          );
        },
      );
    }

    final uri = retirerPhoto ? null : photoUri(widget.utilisateur?['photo']);
    return uri == null
        ? const CircleAvatar(radius: 50, child: Icon(Icons.person, size: 50))
        : ClipOval(
            child: Image.network(
              uri.toString(),
              width: 100,
              height: 100,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const CircleAvatar(radius: 50, child: Icon(Icons.person)),
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.utilisateur != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          editing ? 'Modifier l’utilisateur' : 'Ajouter un utilisateur',
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  photo(),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: enregistrement ? null : choisirPhoto,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Choisir une photo'),
                      ),
                      if (photoSelectionnee != null ||
                          (widget.utilisateur?['photo'] != null &&
                              !retirerPhoto))
                        TextButton(
                          onPressed: enregistrement
                              ? null
                              : () => setState(() => retirerPhoto = true),
                          child: const Text('Retirer la photo'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nomController,
                    decoration: const InputDecoration(
                      labelText: 'Nom complet',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Saisissez un nom.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Adresse e-mail',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || !value.contains('@')
                        ? 'Adresse e-mail invalide.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    decoration: const InputDecoration(
                      labelText: 'Rôle',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'admin',
                        child: Text('Administrateur'),
                      ),
                      const DropdownMenuItem(
                        value: 'client',
                        child: Text('Client'),
                      ),
                      if (role == 'agent')
                        const DropdownMenuItem(
                          value: 'agent',
                          child: Text('Agent'),
                        ),
                    ],
                    onChanged: enregistrement
                        ? null
                        : (value) {
                            if (value != null) setState(() => role = value);
                          },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: editing
                          ? 'Nouveau mot de passe (facultatif)'
                          : 'Mot de passe',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (!editing && (value == null || value.length < 8)) {
                        return 'Minimum 8 caractères.';
                      }
                      if (value != null &&
                          value.isNotEmpty &&
                          value.length < 8) {
                        return 'Minimum 8 caractères.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: enregistrement ? null : enregistrer,
                      icon: enregistrement
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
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
