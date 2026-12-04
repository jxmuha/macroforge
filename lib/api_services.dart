import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'models/user_profile.dart';

class ApiService {
  static const String _configuredBaseUrl =
      String.fromEnvironment('API_BASE_URL');
  static const Duration _timeout = Duration(seconds: 10);

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/macroforge_api';
    }
    return 'http://localhost/macroforge_api';
  }

  static Uri imageUri(String imageUrl) {
    final uri = Uri.tryParse(imageUrl);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return uri;
    }
    final apiBaseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    return Uri.parse(apiBaseUrl).resolve(imageUrl);
  }

  static Future<List<Map<String, dynamic>>> getFoods() async {
    final response =
        await http.get(Uri.parse('$baseUrl/get_foods.php')).timeout(_timeout);
    final decoded = _decodeResponse(response);

    if (response.statusCode == 200) {
      if (decoded is! List) {
        throw const FormatException('Expected a JSON array of foods.');
      }
      return decoded
          .map((food) => Map<String, dynamic>.from(food as Map))
          .toList();
    }

    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static Future<UserProfile> registerUser({
    required String name,
    required String email,
    required String password,
    required int calorieTarget,
    required int proteinTarget,
    required int carbsTarget,
    required int fatTarget,
    required String goal,
    required double heightCm,
    required double weightKg,
  }) async {
    final response = await _authRequest({
      'action': 'register',
      'full_name': name,
      'email': email,
      'password': password,
      'calorie_target': calorieTarget.toString(),
      'protein_target': proteinTarget.toString(),
      'carbs_target': carbsTarget.toString(),
      'fat_target': fatTarget.toString(),
      'goal': goal,
      'height_cm': heightCm.toString(),
      'weight_kg': weightKg.toString(),
    }, successStatus: 201);
    return _authenticatedUserFromJson(response);
  }

  static Future<UserProfile> updateUserWeight({
    required String userToken,
    required double weightKg,
    int? calorieTarget,
    int? proteinTarget,
    int? carbsTarget,
    int? fatTarget,
  }) async {
    final body = <String, dynamic>{
      'action': 'update_weight',
      'weight_kg': weightKg,
    };
    if (calorieTarget != null) body['target_calories'] = calorieTarget;
    if (proteinTarget != null) body['target_protein'] = proteinTarget;
    if (carbsTarget != null) body['target_carbs'] = carbsTarget;
    if (fatTarget != null) body['target_fat'] = fatTarget;

    final response = await http
        .post(
          Uri.parse('$baseUrl/auth.php'),
          headers: {
            'Authorization': 'Bearer $userToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded is! Map) {
      throw Exception(_errorMessage(decoded, response.statusCode));
    }
    final user = decoded['user'];
    if (user is! Map) {
      throw const FormatException('The API did not return an updated user.');
    }
    return _userFromJson(
      Map<String, dynamic>.from(user),
      authToken: userToken,
    );
  }

  static Future<UserProfile> loginUser({
    required String email,
    required String password,
  }) async {
    final response = await _authRequest({
      'action': 'login',
      'email': email,
      'password': password,
    });
    return _authenticatedUserFromJson(response);
  }

  static Future<String> loginAdmin({
    required String adminId,
    required String passcode,
  }) async {
    final response = await _authRequest({
      'action': 'admin_login',
      'admin_id': adminId,
      'passcode': passcode,
    });
    final token = response['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('The API did not return an admin token.');
    }
    return token;
  }

  static Future<Map<String, dynamic>> _authRequest(
    Map<String, String> body, {
    int successStatus = 200,
  }) async {
    final response = await http
        .post(Uri.parse('$baseUrl/auth.php'), body: body)
        .timeout(_timeout);
    final decoded = _decodeResponse(response);

    if (response.statusCode == successStatus && decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static UserProfile _userFromJson(
    Map<String, dynamic> json, {
    String? authToken,
  }) {
    return UserProfile(
      name: json['full_name'] as String,
      email: json['email'] as String,
      calorieTarget: (json['target_calories'] as num).toInt(),
      proteinTarget: (json['target_protein'] as num).toInt(),
      carbsTarget: (json['target_carbs'] as num).toInt(),
      fatTarget: (json['target_fat'] as num).toInt(),
      goal: json['goal'] as String? ?? 'maintain',
      heightCm: (json['height_cm'] as num?)?.toDouble() ?? 175.0,
      weightKg: (json['weight_kg'] as num?)?.toDouble() ?? 75.0,
      authToken: json['token'] as String? ?? authToken,
    );
  }

  static UserProfile _authenticatedUserFromJson(
    Map<String, dynamic> response,
  ) {
    final token = response['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('The API did not return a user token.');
    }
    return _userFromJson({
      ...Map<String, dynamic>.from(response['user'] as Map),
      'token': token,
    });
  }

  static Future<Map<String, dynamic>> getDailyLog({
    required String userToken,
    required String date,
  }) async {
    final uri = Uri.parse('$baseUrl/daily_log.php').replace(
      queryParameters: {'date': date},
    );
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $userToken'},
    ).timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode == 200 && decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static Future<void> saveDailyLog({
    required String userToken,
    required String date,
    required List<Map<String, dynamic>> entries,
  }) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/daily_log.php'),
          headers: {
            'Authorization': 'Bearer $userToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'date': date, 'entries': entries}),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode == 200 && decoded is Map) return;
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static Future<Map<String, dynamic>> addFood({
    required String adminToken,
    required String name,
    required String category,
    required String servingSize,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    XFile? image,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/admin_add_food.php'),
    )
      ..headers['Authorization'] = 'Bearer $adminToken'
      ..fields.addAll({
        'name': name,
        'category': category,
        'serving_size': servingSize,
        'calories': calories.toString(),
        'protein': protein.toString(),
        'carbs': carbs.toString(),
        'fat': fat.toString(),
      });
    if (image != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        await image.readAsBytes(),
        filename: image.name,
      ));
    }

    final streamedResponse = await request.send().timeout(_timeout);
    final response =
        await http.Response.fromStream(streamedResponse).timeout(_timeout);
    final decoded = _decodeResponse(response);

    if (response.statusCode == 201 && decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }

    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static dynamic _decodeResponse(http.Response response) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw FormatException(
        'The API returned invalid JSON (HTTP ${response.statusCode}).',
      );
    }
  }

  static String _errorMessage(dynamic response, int statusCode) {
    if (response is Map && response['error'] is String) {
      return 'HTTP $statusCode: ${response['error']}';
    }
    return 'Request failed with HTTP $statusCode.';
  }
}
