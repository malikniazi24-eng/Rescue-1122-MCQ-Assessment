import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'services/ai_mcq_generator_service.dart';
import 'services/firestore_question_service.dart';

class AdminMcqScreen extends StatefulWidget {
  const AdminMcqScreen({super.key});

  @override
  State<AdminMcqScreen> createState() => _AdminMcqScreenState();
}

class _AdminMcqScreenState extends State<AdminMcqScreen> {
  final _aiService = AiMcqGeneratorService();
  final _firestoreService = FirestoreQuestionService();
  final _textController = TextEditingController();

  String _selectedDesignation = FirestoreQuestionService.designations.first;
  int _questionCount = 10;
  Uint8List? _pdfBytes;
  String? _pdfFileName;

  bool _isGenerating = false;
  bool _isPublishing = false;
  List<CloudMcqQuestion> _generatedMcqs = [];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (files.isNotEmpty) {
      final file = files.first;
      final bytes = await file.readAsBytes();
      setState(() {
        _pdfBytes = bytes;
        _pdfFileName = file.name;
      });
    }
  }

  Future<void> _generateMcqs() async {
    if (_pdfBytes == null && _textController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload a PDF book or paste study text first.'),
        ),
      );
      return;
    }

    setState(() {
      _isGenerating = true;
      _generatedMcqs = [];
    });

    try {
      final mcqs = await _aiService.generateFromMaterial(
        designation: _selectedDesignation,
        count: _questionCount,
        rawText: _textController.text,
        pdfBytes: _pdfBytes,
      );
      setState(() => _generatedMcqs = mcqs);
      if (mounted && mcqs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No MCQs returned. Try smaller text or a clearer PDF.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Generation error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _publishAllToFirestore() async {
    if (_generatedMcqs.isEmpty) return;
    setState(() => _isPublishing = true);

    try {
      for (final mcq in _generatedMcqs) {
        await _firestoreService.addQuestion(
          designation: mcq.designation,
          question: mcq.question,
          options: mcq.options,
          correctIndex: mcq.correctIndex,
        );
      }
      final savedCount = _generatedMcqs.length;
      setState(() {
        _generatedMcqs = [];
        _pdfBytes = null;
        _pdfFileName = null;
        _textController.clear();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Published $savedCount MCQs for $_selectedDesignation!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Publish error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Auto MCQ Generator (PDF / Text)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField(
                    initialValue: _selectedDesignation,
                    decoration: const InputDecoration(
                      labelText: 'Designation',
                      border: OutlineInputBorder(),
                    ),
                    items: FirestoreQuestionService.designations
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedDesignation = val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 130,
                  child: DropdownButtonFormField(
                    initialValue: _questionCount,
                    decoration: const InputDecoration(
                      labelText: 'MCQs',
                      border: OutlineInputBorder(),
                    ),
                    items: [5, 10, 15, 20, 30]
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n Qs')))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _questionCount = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  _pdfFileName == null
                      ? 'Select PDF Book / Study Material'
                      : 'Selected: $_pdfFileName',
                ),
              ),
            ),
            if (_pdfFileName != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() {
                    _pdfBytes = null;
                    _pdfFileName = null;
                  }),
                  child: const Text('Remove PDF'),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Or Paste Book / SOP Text Here',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isGenerating ? null : _generateMcqs,
              icon: const Icon(Icons.auto_awesome),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  _isGenerating
                      ? 'Generating MCQs from Material...'
                      : 'Generate MCQs Automatically',
                ),
              ),
            ),
            if (_generatedMcqs.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Generated Preview (${_generatedMcqs.length} MCQs)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 10),
              ...List.generate(_generatedMcqs.length, (i) {
                final mcq = _generatedMcqs[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Q${i + 1}. ${mcq.question}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        ...List.generate(mcq.options.length, (optIdx) {
                          final isRight = optIdx == mcq.correctIndex;
                          return Text(
                            '${String.fromCharCode(65 + optIdx)}) ${mcq.options[optIdx]}${isRight ? '  ✓ (Correct)' : ''}',
                            style: TextStyle(
                              color: isRight ? Colors.green.shade800 : null,
                              fontWeight: isRight ? FontWeight.bold : null,
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _isPublishing ? null : _publishAllToFirestore,
                icon: const Icon(Icons.cloud_done),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    _isPublishing
                        ? 'Saving to Firestore...'
                        : 'Save All ${_generatedMcqs.length} MCQs for Candidates',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}