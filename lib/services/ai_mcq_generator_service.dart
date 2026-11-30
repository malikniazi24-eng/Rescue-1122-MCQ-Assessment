import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'firestore_question_service.dart';

class AiMcqGeneratorService {
  Future<List<CloudMcqQuestion>> generateFromMaterial({
    required String designation,
    required int count,
    String? rawText,
    Uint8List? pdfBytes,
  }) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash',
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
      ),
    );

    final prompt = '''
You are an expert Rescue 1122 Punjab exam setter for the designation "$designation".
Analyze the provided study material and generate exactly $count high-quality multiple-choice questions (MCQs).

Rules:
- Every question must come strictly from the provided material.
- Provide exactly 4 clear options per question.
- "correctIndex" must be an integer from 0 to 3 matching the right option.
- Return ONLY a valid JSON array using this exact schema:
[
  {
    "question": "Question text here?",
    "options": ["Option A", "Option B", "Option C", "Option D"],
    "correctIndex": 0
  }
]
''';

    final parts = <Part>[TextPart(prompt)];

    if (pdfBytes != null && pdfBytes.isNotEmpty) {
      parts.add(InlineDataPart('application/pdf', pdfBytes));
    }
    if (rawText != null && rawText.trim().isNotEmpty) {
      parts.add(TextPart('Study Material:\n${rawText.trim()}'));
    }

    final response = await model.generateContent([Content.multi(parts)]);
    final text = response.text ?? '[]';

    final decoded = jsonDecode(text);
    if (decoded is! List) return [];

    final generated = <CloudMcqQuestion>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        final opts = item['options'] is List
            ? (item['options'] as List).map((e) => e.toString()).toList()
            : <String>[];
        final idx = item['correctIndex'] is int ? item['correctIndex'] as int : 0;
        if (opts.length == 4 && idx >= 0 && idx < 4) {
          generated.add(
            CloudMcqQuestion(
              id: '',
              designation: designation,
              question: (item['question'] ?? '').toString(),
              options: opts,
              correctIndex: idx,
            ),
          );
        }
      }
    }
    return generated;
  }
}