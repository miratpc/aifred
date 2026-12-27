import 'package:http/http.dart' as http;
import 'dart:convert';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  // Set at build time: --dart-define=API_BASE_URL=https://your-server
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );
  static String? currentToken;
  static int? currentUserId;

  // Every endpoint except sign-up and login needs these
  static Map<String, String> get authHeaders => {
        if (currentToken != null) 'Authorization': 'Bearer $currentToken',
      };

  static Map<String, String> get _jsonHeaders => {
        ...authHeaders,
        'Content-Type': 'application/json',
      };

  static Future<String> createUser(
      {required String username,
      required String firstName,
      required String lastName,
      required String email,
      required String password,
      required String birthdate,
      required String gender,
      double? height}) async {
    final url = Uri.parse('$baseUrl/add-user');

    final payload = {
      "username": username,
      "firstName": firstName,
      "lastName": lastName,
      "email": email,
      "password": password,
      "birthDate": birthdate,
      "gender": gender,
      if (height != null) "height": height,
    };
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    final responseBody = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return "Account created successfully!";
    } else if (response.statusCode == 422) {
      // Handle validation errors
      return responseBody["detail"][0]["msg"] ?? "Validation error";
    } else if (response.statusCode == 409) {
      return responseBody["detail"] ?? "Conflict error";
    } else {
      // Handle other errors
      return "Failed to create account: ${response.statusCode}";
    }
  }

  static Future<String?> loginUser(String email, String password) async {
    final url = Uri.parse('$baseUrl/login');

    final payload = {
      "email": email,
      "password": password,
    };

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      currentToken = data['access_token'];
      currentUserId = data['user_id'];
      // final storage = FlutterSecureStorage();
      // await storage.write(key: 'jwt_token', value: currentToken);
      // await storage.write(key: 'user_id', value: currentUserId.toString());
      return data['access_token'];
    } else {
      return null;
    }
  }

  static Future<int?> getUserIdFromToken(String token) async {
    final url = Uri.parse('$baseUrl/me');
    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['id'];
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> getChats(int userId) async {
    final url = Uri.parse('$baseUrl/chats/$userId');
    final response = await http.get(url, headers: authHeaders);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      return [];
    }
  }

  static Future<List<dynamic>> fetchLeaderboard() async {
    final response = await http.get(
      Uri.parse('$baseUrl/leaderboard'),
      headers: authHeaders,
    );
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded;
      } else {
        throw Exception("Expected a list but got: ${decoded.runtimeType}");
      }
    } else {
      throw Exception("Failed to load leaderboard");
    }
  }

  static Future<bool> sendMessage({
    required int userId,
    required int chatId,
    required String content,
  }) async {
    final url = Uri.parse('$baseUrl/chats/$userId/$chatId');

    final response = await http.post(
      url,
      headers: _jsonHeaders,
      body: jsonEncode({'content': content}),
    );

    if (response.statusCode == 200) {
      return true;
    } else {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getChatDetails({
    required int userId,
    required int chatId,
  }) async {
    final url = Uri.parse('$baseUrl/chats/$userId/$chatId');

    final response = await http.get(url, headers: authHeaders);
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      return null;
    }
  }

  static Future<bool> deleteChat(int userId, int chatId) async {
    final url = Uri.parse('$baseUrl/chats/$userId/$chatId');

    final response = await http.delete(url, headers: authHeaders);

    if (response.statusCode == 200) {
      return true;
    } else {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> createChat(
      int userId, String title) async {
    final url = Uri.parse('$baseUrl/chats/$userId');

    final response = await http.post(
      url,
      headers: _jsonHeaders,
      body: jsonEncode({'title': title}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      return null;
    }
  }

  static Future<Map<String, dynamic>> getUser(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId'),
      headers: authHeaders,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load user');
    }
  }

  static Future<List<dynamic>> getUserMetrics(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId/metrics'),
      headers: authHeaders,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load metrics');
    }
  }

  static Future<void> updateUser(
      int userId, Map<String, dynamic> updatedData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/users/$userId'),
      headers: _jsonHeaders,
      body: jsonEncode(updatedData),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update user');
    }
  }

  static Future<List<dynamic>> getFollowing(int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/users/$userId/following'),
      headers: authHeaders,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Failed to load following');
  }

  static Future<List<dynamic>> getFollowers(int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/users/$userId/followers'),
      headers: authHeaders,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Failed to load followers');
  }

  static Future<Map<String, dynamic>> getFollowersFollowingStats(
      int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/users/$userId/followers-following-stats'),
      headers: authHeaders,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Failed to load followers-following stats');
  }

  static Future<bool> isFollowing(int userId, int otherUserId) async {
    final following = await getFollowing(currentUserId!);
    if (following.isNotEmpty) {
      for (var user in following) {
        if (user['id'] == otherUserId) {
          return true;
        }
      }
    }
    return false;
  }

  static Future<List<dynamic>> getSuggested(int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/users/$userId/suggested-follows'),
      headers: authHeaders,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Failed to load suggested users');
  }

  static Future<bool> followUser(int userId, int followUserId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/users/$userId/follow/$followUserId'),
      headers: _jsonHeaders,
    );
    return res.statusCode == 200;
  }

  static Future<bool> unfollowUser(int userId, int unfollowUserId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/users/$userId/unfollow/$unfollowUserId'),
      headers: _jsonHeaders,
    );
    return res.statusCode == 200;
  }

  static Future<Map<String, String>> getUserSuggestions(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId/suggestions'),
      headers: authHeaders,
    );
    if (response.statusCode != 200) {
      throw Exception(_errorDetail(response.body));
    }
    final data = jsonDecode(response.body);

    return {
      'workout1': data['workout_suggestion_1'] ?? '',
      'workout2': data['workout_suggestion_2'] ?? '',
      'workout3': data['workout_suggestion_3'] ?? '',
      'workout4': data['workout_suggestion_4'] ?? '',
      'nutrition1': data['nutrition_suggestion_1'] ?? '',
      'nutrition2': data['nutrition_suggestion_2'] ?? '',
      'nutrition3': data['nutrition_suggestion_3'] ?? '',
      'nutrition4': data['nutrition_suggestion_4'] ?? '',
    };
  }

  static Future<Map<String, dynamic>> getUserStats(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId/stats'),
      headers: authHeaders,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load user stats');
    }
  }

  static Future<Map<String, String>> predictImage(
      int userId, String imagePath) async {
    final url = Uri.parse('$baseUrl/users/$userId/predict-image');

    final request = http.MultipartRequest('POST', url);
    request.headers.addAll(authHeaders);
    request.files.add(await http.MultipartFile.fromPath('file', imagePath));

    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode != 200) {
      throw Exception(_errorDetail(response.body));
    }
    return Map<String, String>.from(jsonDecode(response.body));
  }

  // The backend explains errors in a "detail" field
  static String _errorDetail(String body) {
    try {
      final detail = jsonDecode(body)['detail'];
      if (detail is String) return detail;
    } catch (_) {
      // not JSON
    }
    return 'Request failed';
  }

  // create a new metriclog for a user
  // @app.post("/users/{user_id}/metrics/by-type/{metric_type}/logs", response_model=list[MetricLogRead])
// def create_user_metric_log_by_type(
  static Future<bool> createUserMetricLogByType(
      int userId, String metricType, String value) async {
    final url =
        Uri.parse('$baseUrl/users/$userId/metrics/by-type/$metricType/logs');

    final response = await http.post(
      url,
      headers: _jsonHeaders,
      body: jsonEncode({'value': value}),
    );

    return response.statusCode == 200;
  }
}
