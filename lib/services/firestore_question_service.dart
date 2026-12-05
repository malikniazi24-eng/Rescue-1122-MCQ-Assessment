import 'package:cloud_firestore/cloud_firestore.dart';

class CloudMcqQuestion {
  final String id;
  final String designation;
  final String question;
  final List<String> options;
  final int correctIndex;

  const CloudMcqQuestion({
    required this.id,
    required this.designation,
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  factory CloudMcqQuestion.fromDoc(DocumentSnapshot doc) {
    final rawData = doc.data();
    final data =
        rawData is Map<String, dynamic> ? rawData : <String, dynamic>{};
    final rawOptions = data['options'];
    final optionsList = rawOptions is List
        ? rawOptions.map((item) => item.toString()).toList()
        : <String>[];
    final rawIndex = data['correctIndex'];
    final indexValue = rawIndex is int ? rawIndex : 0;

    return CloudMcqQuestion(
      id: doc.id,
      designation: (data['designation'] ?? '').toString(),
      question: (data['question'] ?? '').toString(),
      options: optionsList,
      correctIndex: indexValue,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'designation': designation,
      'question': question,
      'options': options,
      'correctIndex': correctIndex,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class FirestoreQuestionService {
  static const List<String> designations = [
    'RSO',
    'SC',
    'SI',
    'LFR',
    'JCO',
    'FDR',
    'EMT',
    'HTV',
    'LTV',
    'CADRE',
  ];

  final CollectionReference _questionsRef =
      FirebaseFirestore.instance.collection('questions');

  Future<void> addQuestion({
    required String designation,
    required String question,
    required List<String> options,
    required int correctIndex,
  }) async {
    await _questionsRef.add({
      'designation': designation,
      'question': question.trim(),
      'options': options.map((e) => e.trim()).toList(),
      'correctIndex': correctIndex,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<CloudMcqQuestion>> fetchByDesignation(String designation) async {
    final snapshot = await _questionsRef
        .where('designation', isEqualTo: designation)
        .get();
    return snapshot.docs.map(CloudMcqQuestion.fromDoc).toList();
  }
}