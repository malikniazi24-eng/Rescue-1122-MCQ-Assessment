import 'package:flutter/material.dart';
import 'candidate_storage.dart';
import 'signature_footer.dart';

class ResultScreen extends StatefulWidget {
  final int score;
  final int totalQuestions;
  final String? candidateEmail;
  final String? designation;

  const ResultScreen({
    super.key,
    required this.score,
    required this.totalQuestions,
    this.candidateEmail,
    this.designation,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.candidateEmail != null && widget.candidateEmail!.isNotEmpty) {
      CandidateStorage.recordExamAttempt(
        email: widget.candidateEmail!,
        score: widget.score,
        totalQuestions: widget.totalQuestions,
        designation: widget.designation,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double percentage = widget.totalQuestions == 0
        ? 0
        : (widget.score / widget.totalQuestions) * 100;
    final designationText =
        (widget.designation != null && widget.designation!.isNotEmpty)
            ? widget.designation!
            : 'General';

    return Scaffold(
      appBar: AppBar(title: const Text('Exam Result')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.emoji_events,
                            size: 64,
                            color: Colors.amber,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Designation: $designationText',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Score: ${widget.score} / ${widget.totalQuestions}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Percentage: ${percentage.toStringAsFixed(1)}%',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 14.0),
                              child: Text('Back to Profile & History'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const AppSignatureFooter(),
            ],
          ),
        ),
      ),
    );
  }
}