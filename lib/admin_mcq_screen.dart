import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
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

  late final Set<String> _selectedDesignations = {
    FirestoreQuestionService.designations.first,
  };
  int _questionCount = 10;
  Uint8List? _pdfBytes;
  String? _pdfFileName;

  bool _isGenerating = false;
  bool _isPublishing = false;
  String _progressText = '';
  int _publishSavedCount = 0;
  int _publishTotalCount = 0;
  List<CloudMcqQuestion> _generatedMcqs = [];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _toggleDesignation(String designation, bool selected) {
    setState(() {
      if (selected) {
        _selectedDesignations.add(designation);
      } else {
        _selectedDesignations.remove(designation);
      }
    });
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
    if (_selectedDesignations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one designation first.'),
        ),
      );
      return;
    }
    if (_pdfBytes == null && _textController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload a PDF book or paste study text first.'),
        ),
      );
      return;
    }

    final designations = _selectedDesignations.toList();
    final totalTarget = designations.length * _questionCount;

    setState(() {
      _isGenerating = true;
      _generatedMcqs = [];
      _progressText =
          'Starting generation (0/$totalTarget across ${designations.length} designation(s))...';
    });

    try {
      final allGenerated = <CloudMcqQuestion>[];
      int completedBeforeCurrent = 0;
      final batchStamp = DateTime.now().microsecondsSinceEpoch;

      for (final designation in designations) {
        final mcqsForRole = await _aiService.generateFromMaterial(
          designation: designation,
          count: _questionCount,
          rawText: _textController.text,
          pdfBytes: _pdfBytes,
          onProgress: (generatedSoFar, target) {
            if (mounted) {
              final overallDone = completedBeforeCurrent + generatedSoFar;
              setState(() {
                _progressText =
                    '[$designation] Generated $generatedSoFar/$target ($overallDone/$totalTarget total)...';
              });
            }
          },
        );

        for (var idx = 0; idx < mcqsForRole.length; idx++) {
          final item = mcqsForRole[idx];
          allGenerated.add(
            CloudMcqQuestion(
              id: '${designation}_${batchStamp}_${allGenerated.length}_$idx',
              designation: designation,
              question: item.question,
              questionUr: item.questionUr,
              options: List<String>.from(item.options),
              correctIndex: item.correctIndex,
            ),
          );
        }
        completedBeforeCurrent += mcqsForRole.length;
      }

      if (!mounted) return;
      setState(() => _generatedMcqs = allGenerated);
      if (allGenerated.isEmpty) {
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
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _progressText = '';
        });
      }
    }
  }

  Future<void> _publishAllToFirestore() async {
    if (_generatedMcqs.isEmpty) return;
    final total = _generatedMcqs.length;
    final usedDesignations = _generatedMcqs
        .map((q) => q.designation)
        .toSet()
        .join(', ');

    setState(() {
      _isPublishing = true;
      _publishSavedCount = 0;
      _publishTotalCount = total;
    });

    try {
      int saved = 0;
      for (final mcq in _generatedMcqs) {
        await _firestoreService.addQuestion(
          designation: mcq.designation,
          question: mcq.question,
          questionUr: mcq.questionUr,
          options: mcq.options,
          correctIndex: mcq.correctIndex,
        );
        saved++;
        if (mounted && (saved % 25 == 0 || saved == total)) {
          setState(() => _publishSavedCount = saved);
        }
      }
      if (!mounted) return;
      setState(() {
        _generatedMcqs = [];
        _pdfBytes = null;
        _pdfFileName = null;
        _textController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Published $saved MCQs for $usedDesignations!'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Publish error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPublishing = false;
          _publishSavedCount = 0;
          _publishTotalCount = 0;
        });
      }
    }
  }

  void _showRegisteredCandidatesDialog(List<QueryDocumentSnapshot> docs) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Registered Candidates (${docs.length})'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: docs.isEmpty
              ? const Center(child: Text('No registrations yet.'))
              : ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final raw = docs[index].data();
                    final data = raw is Map<String, dynamic>
                        ? raw
                        : <String, dynamic>{};
                    final name = (data['name'] ?? 'Unknown').toString();
                    final email = (data['email'] ?? docs[index].id).toString();
                    final designation =
                        (data['designation'] ?? 'N/A').toString();
                    final empCode = (data['employeeCode'] ?? 'N/A').toString();
                    final district = (data['district'] ?? 'N/A').toString();

                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text(name),
                      subtitle: Text(
                        '$email\nDesignation: $designation | Emp Code: $empCode | District: $district',
                      ),
                      isThreeLine: true,
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewLimit =
        _generatedMcqs.length > 30 ? 30 : _generatedMcqs.length;
    final totalPlanned = _selectedDesignations.length * _questionCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Auto MCQ Generator (PDF / Text)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('candidates')
                  .snapshots(),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];
                return Card(
                  color: Colors.indigo.shade50,
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: const Icon(Icons.people, color: Colors.indigo),
                    title: Text(
                      snapshot.hasError
                          ? 'Registrations: Error loading'
                          : 'Total Registrations: ${docs.length}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle:
                        const Text('Tap View List to see candidate emails'),
                    trailing: TextButton(
                      onPressed: () => _showRegisteredCandidatesDialog(docs),
                      child: const Text('View List'),
                    ),
                  ),
                );
              },
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Designations (Select 1 or more)',
                      border: OutlineInputBorder(),
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: FirestoreQuestionService.designations.map((d) {
                        final isSelected = _selectedDesignations.contains(d);
                        return FilterChip(
                          label: Text(d),
                          selected: isSelected,
                          onSelected: (val) => _toggleDesignation(d, val),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 145,
                  child: DropdownButtonFormField(
                    initialValue: _questionCount,
                    decoration: const InputDecoration(
                      labelText: 'MCQs / Role',
                      border: OutlineInputBorder(),
                    ),
                    items: [10, 20, 30, 50, 100, 250, 500, 1000]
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
                      : 'Generate MCQs ($totalPlanned Total)',
                ),
              ),
            ),
            if (_isGenerating && _progressText.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_progressText)),
                ],
              ),
            ],
            if (_generatedMcqs.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Generated ${_generatedMcqs.length} MCQs'
                '${_generatedMcqs.length > previewLimit ? ' (Showing first $previewLimit in preview; all ${_generatedMcqs.length} will save)' : ''}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 10),
              ...List.generate(previewLimit, (i) {
                final mcq = _generatedMcqs[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Q${i + 1} [${mcq.designation}]. ${mcq.question}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (mcq.questionUr.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                mcq.questionUr,
                                style: const TextStyle(
                                  height: 1.55,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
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
                        ? 'Saving to Firestore ($_publishSavedCount/$_publishTotalCount)...'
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