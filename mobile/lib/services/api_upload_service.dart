import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiUploadService {
  static Future<http.Response> send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    required Map<String, dynamic> data,
    XFile? image,
    String imageField = 'photo_file',
  }) async {
    if (image == null) {
      final request = http.Request(method, uri)
        ..headers.addAll(headers)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(data);

      return http.Response.fromStream(await request.send());
    }

    final request = http.MultipartRequest(
      method == 'PUT' || method == 'PATCH' ? 'POST' : method,
      uri,
    )..headers.addAll(headers);

    if (request.method != method) {
      request.fields['_method'] = method;
    }

    data.forEach((key, value) {
      request.fields[key] = value?.toString() ?? '';
    });

    request.files.add(
      http.MultipartFile.fromBytes(
        imageField,
        await image.readAsBytes(),
        filename: image.name,
      ),
    );

    return http.Response.fromStream(await request.send());
  }
}
