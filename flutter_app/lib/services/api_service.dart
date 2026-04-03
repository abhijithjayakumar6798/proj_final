import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';
import 'dart:typed_data';

class ApiService {
  static const String baseUrl = 'https://questify-backend-production-8e81.up.railway.app';

  Future<Map<String, String>> get _headers async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> sendMessage({
    required String question,
    required String subject,
    required List<ChatMessage> history,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat'),
      headers: await _headers,
      body: json.encode({
        'question': question,
        'subject': subject,
        'chat_history': history.map((m) => m.toJson()).toList(),
      }),
    );
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception('Chat failed: ${response.body}');
  }

  Future<List<String>> fetchDocuments({required String subject}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/documents/$subject'),
      headers: await _headers,
    );
    if (response.statusCode == 200) {
      return List<String>.from(json.decode(response.body)['documents'] ?? []);
    }
    return [];
  }

Future<Map<String, dynamic>> uploadDocument({
    required Uint8List bytes,
    required String fileName,
    required String subject,
  }) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['subject'] = subject;
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception('Upload failed: ${response.body}');
  }
  Future<void> deleteDocument({
  required String subject,
  required String fileName,
}) async {
  final response = await http.delete(
    Uri.parse('$baseUrl/documents/$subject/$fileName'),
    headers: await _headers,
  );
  if (response.statusCode != 200) {
    throw Exception('Delete failed: ${response.body}');
  }
}

  Future<List<Map<String, String>>> generateFlashCards({required String subject}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/flashcards'),
      headers: await _headers,
      body: json.encode({'subject': subject}),
    );
    if (response.statusCode == 200) {
      return List<Map<String, String>>.from(
        (json.decode(response.body)['cards'] as List)
            .map((c) => Map<String, String>.from(c)),
      );
    }
    throw Exception('Flash cards failed');
  }

  Future<List<Map<String, dynamic>>> generateQuiz({required String subject}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/quiz'),
      headers: await _headers,
      body: json.encode({'subject': subject}),
    );
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(
          json.decode(response.body)['questions']);
    }
    throw Exception('Quiz generation failed');
  }

  Future<List<String>> generateCheckpoints({required String topic}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/plan'),
      headers: await _headers,
      body: json.encode({'question': topic}),
    );
    if (response.statusCode == 200) {
      return List<String>.from(json.decode(response.body)['checkpoints'] ?? []);
    }
    return [];
  }

  Future<bool> healthCheck() async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}