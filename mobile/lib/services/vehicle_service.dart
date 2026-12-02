
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class VehicleService {
  final String token;

  VehicleService({required this.token});

  Map<String, String> get headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  dynamic verifierReponse(http.Response response) {
    final data = jsonDecode(
      utf8.decode(response.bodyBytes),
    );

    if (response.statusCode >= 200 &&
        response.statusCode < 300) {
      return data;
    }

    if (data is Map) {
      throw Exception(
        data['message'] ?? 'Erreur du serveur',
      );
    }

    throw Exception('Erreur du serveur');
  }

  // Consulter tous les véhicules
  Future<List<dynamic>> getVehicles() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/vehicles'),
      headers: headers,
    ).timeout(const Duration(seconds: 15));

    return verifierReponse(response) as List<dynamic>;
  }

  // Ajouter un véhicule
  Future<void> ajouterVehicle(
    Map<String, dynamic> vehicle,
  ) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/vehicles'),
      headers: headers,
      body: jsonEncode(vehicle),
    ).timeout(const Duration(seconds: 15));

    verifierReponse(response);
  }

  // Modifier un véhicule
  Future<void> modifierVehicle(
    int id,
    Map<String, dynamic> vehicle,
  ) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/vehicles/$id'),
      headers: headers,
      body: jsonEncode(vehicle),
    ).timeout(const Duration(seconds: 15));

    verifierReponse(response);
  }

  // Supprimer un véhicule
  Future<void> supprimerVehicle(int id) async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/vehicles/$id'),
      headers: headers,
    ).timeout(const Duration(seconds: 15));

    verifierReponse(response);
  }
}
