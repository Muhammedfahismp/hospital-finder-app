import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hospital_finding/utils/ai_config.dart';

class GeminiService {
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';

  Future<String> analyzeSymptoms(String symptoms) async {
    final prompt = _composePrompt(symptoms);
    final uri = Uri.parse('$_endpoint?key=$geminiApiKey');
    final headers = {
      'Content-Type': 'application/json',
    };
    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ]
        }
      ]
    });

    http.Response res;
    try {
      res = await http
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return 'Unable to analyze symptoms right now (network/timeout). Please try again.';
    }
    if (res.statusCode != 200) {
      // Return a friendly message instead of throwing to keep UI responsive
      return 'Unable to analyze symptoms right now (service error ${res.statusCode}). Please try again later.';
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final candidates = json['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      return 'No analysis available at the moment.';
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List?;
    if (parts == null || parts.isEmpty) {
      return 'No analysis available at the moment.';
    }
    final first = parts.first as Map<String, dynamic>;
    final text = (first['text'] ?? '').toString().trim();
    return text.isEmpty ? 'No analysis available at the moment.' : text;
  }

  String _composePrompt(String symptoms) {
    return '''You are a medical triage assistant. Task: analyze the user's symptoms and provide a concise, plain-language summary with:
- Possible common causes (non-exhaustive)
- Immediate red flags that require urgent care, if any
- Practical next steps (self-care or seek medical advice)

Constraints:
- Do NOT provide a diagnosis. This is informational guidance only.
- Keep under 8 bullet points and under ~300 words.
 - If the input is NOT health/medical related, refuse and reply exactly: "I can only help with medical symptom guidance. Please enter health-related symptoms." Do not add anything else.
 - If asked for definitive diagnosis or prescriptions, reiterate that you cannot diagnose or prescribe and provide general guidance only.

User symptoms:
$symptoms
''';
  }
}