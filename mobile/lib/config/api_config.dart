import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String serveur = String.fromEnvironment(
    'API_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (serveur.isNotEmpty) {
      return serveur;
    }

    // if (kIsWeb) {
    //   return 'http://127.0.0.1:8001/api';
    // }

    // if (defaultTargetPlatform == TargetPlatform.android) {
    //   return 'http://192.168.1.157:8001/api';
    // }

    // return 'http://192.168.1.41:8001/api';
    return 'https://econome.site/api';
  }
}