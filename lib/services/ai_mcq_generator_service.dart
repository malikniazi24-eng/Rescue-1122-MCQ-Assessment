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
    void Function(int generatedSoFar, int target)? onProgress,
  }) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
      ),
    );

    const int batchSize = 50;
    final int totalBatches = (count / batchSize).ceil();
    final List<CloudMcqQuestion> allGenerated = [];
    final Set<String> seenQuestions = {};

    for (int batchIndex = 0; batchIndex < totalBatches; batchIndex++) {
      final int remaining = count - allGenerated.length;
      if (remaining <= 0) break;
      final int currentBatchTarget =
          remaining > batchSize ? batchSize : remaining;

      final prompt = '''
You are an expert Rescue 1122 Punjab exam setter for the designation "$designation".
This is batch ${batchIndex + 1} of $totalBatches. Focus on covering distinct chapters, topics, rules, numbers, and procedures across the entire provided study material so there is zero repetition.
Generate exactly $currentBatchTarget high-quality, unique multiple-choice questions (MCQs).

Rules:
- Every question must come strictly from the provided material.
- Do NOT repeat basic or previously covered facts; cover deeper details and different sections in each batch.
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
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            final qText = (item['question'] ?? '').toString().trim();
            final normalizedKey = qText.toLowerCase();
            final opts = item['options'] is List
                ? (item['options'] as List).map((e) => e.toString()).toList()
                : <String>[];
            final idx =
                item['correctIndex'] is int ? item['correctIndex'] as int : 0;

            if (qText.isNotEmpty &&
                !seenQuestions.contains(normalizedKey) &&
                opts.length == 4 &&
                idx >= 0 &&
                idx < 4) {
              seenQuestions.add(normalizedKey);
              allGenerated.add(
                CloudMcqQuestion(
                  id: '',
                  designation: designation,
                  question: qText,
                  options: opts,
                  correctIndex: idx,
                ),
              );
            }
          }
        }
      }

      onProgress?.call(allGenerated.length, count);

      if (batchIndex + 1 < totalBatches) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }

    return allGenerated;
  }
}