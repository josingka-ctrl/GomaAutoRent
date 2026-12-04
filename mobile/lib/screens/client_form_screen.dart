import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../services/api_upload_service.dart';
import '../services/photo_url.dart';

class ClientFormScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? client;

  const ClientFormScreen({
    super.key,
    required this.token,
    this.client,
  });

  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  final formKey = GlobalKey<FormState>();
  final nomController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  XFile? photoSelectionnee;
  bool enregistrerEnCours = false;
  bool retirerPhoto = false;

  @override
  void initState() {
    super.initState();
    nomController.text = widget.client?['name']?.toString() ?? '';
    emailController.text = widget.client?['email']?.toString() ?? '';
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
    if (enregistrerEnCours || !formKey.currentState!.validate()) return;

    setState(() {
      enregistrerEnCours = true;
    });

    final client = widget.client;
    final data = <String, dynamic>{
      'name': nomController.text.trim(),
      'email': emailController.text.trim(),
      'photo': retirerPhoto ? null : client?['photo'],
    };

    if (passwordController.text.isNotEmpty) {
      data['password'] = passwordController.text;
    } else if (client == null) {
      data['password'] = '';
    }

    try {
      final response = await ApiUploadService.send(
        uri: Uri.parse(
          client == null
              ? '${ApiConfig.baseUrl}/clients'
              : '${ApiConfig.baseUrl}/clients/${client['id']}',
        ),
        method: client == null ? 'POST' : 'PUT',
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

      final resultat = jsonDecode(utf8.decode(response.bodyBytes));
      final erreurs = resultat is Map ? resultat['errors'] : null;
      final message = erreurs is Map
          ? erreurs.values
              .expand((erreur) => erreur is List ? erreur : [erreur])
              .join('\n')
          : resultat is Map
              ? resultat['message']?.toString()
              : null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message ?? 'Enregistrement impossible (${response.statusCode}).',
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
          enregistrerEnCours = false;
        });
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
              height: 150,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          return Image.memory(
            snapshot.data!,
            height: 150,
            width: 150,
            fit: BoxFit.cover,
          );
        },
      );
    }

    final uri = retirerPhoto ? null : photoUri(widget.client?['photo']);
    if (uri == null) {
      return const CircleAvatar(
        radius: 48,
        child: Icon(Icons.person, size: 48),
      );
    }

    return ClipOval(
      child: Image.network(
        uri.toString(),
        height: 96,
        width: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const CircleAvatar(
          radius: 48,
          child: Icon(Icons.person, size: 48),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modification = widget.client != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(modification ? 'Modifier le client' : 'Ajouter un client'),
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
                  apercuPhoto(),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: enregistrerEnCours ? null : choisirPhoto,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Choisir une photo'),
                      ),
                      if (photoSelectionnee != null ||
                          (widget.client?['photo'] != null && !retirerPhoto))
                        TextButton.icon(
                          onPressed: enregistrerEnCours
                              ? null
                              : () => setState(() {
                                    photoSelectionnee = null;
                                    retirerPhoto = true;
                                  }),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Retirer'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: nomController,
                    enabled: !enregistrerEnCours,
                    decoration: const InputDecoration(
                      labelText: 'Nom complet',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Saisissez le nom du client.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: emailController,
                    enabled: !enregistrerEnCours,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Adresse e-mail',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (!email.contains('@')) {
                        return 'Adresse e-mail invalide.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: passwordController,
                    enabled: !enregistrerEnCours,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: modification
                          ? 'Nouveau mot de passe (facultatif)'
                          : 'Mot de passe',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (!modification &&
                          (value == null || value.length < 8)) {
                        return 'Le mot de passe doit contenir au moins 8 caractères.';
                      }
                      if (value != null && value.isNotEmpty && value.length < 8) {
                        return 'Le mot de passe doit contenir au moins 8 caractères.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: enregistrerEnCours ? null : enregistrer,
                      icon: enregistrerEnCours
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        enregistrerEnCours ? 'Enregistrement...' : 'Enregistrer',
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
