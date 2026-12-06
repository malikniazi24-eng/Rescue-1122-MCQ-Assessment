import 'package:flutter/material.dart';
import 'attempt_review_model.dart';
import 'signature_footer.dart';

class ResultScreen extends StatefulWidget {
  final int score;
  final int totalQuestions;
  final String? candidateEmail;
  final String? designation;
  final List<AttemptReviewItem> reviewItems;

  const ResultScreen({
    super.key,
    required this.score,
    required this.totalQuestions,
    this.candidateEmail,
    this.designation,
    this.reviewItems = const [],
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _showDetailedReview = true;

  @override
  Widget build(BuildContext context) {
    final percentage = widget.totalQuestions > 0
        ? ((widget.score / widget.totalQuestions) * 100).toStringAsFixed(1)
        : '0.0';

    return Scaffold(
      appBar: AppBar(title: const Text('Exam Result')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    widget.designation != null && widget.designation!.isNotEmpty
                        ? '${widget.designation} Attempt Summary'
                        : 'Attempt Summary',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.score} / ${widget.totalQuestions} ($percentage%)',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  if (widget.candidateEmail != null &&
                      widget.candidateEmail!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      widget.candidateEmail!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (widget.reviewItems.isNotEmpty) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                setState(() => _showDetailedReview = !_showDetailedReview);
              },
              icon: Icon(
                _showDetailedReview ? Icons.visibility_off : Icons.visibility,
              ),
              label: Text(
                _showDetailedReview
                    ? 'Hide Answer Review'
                    : 'View Attempt Answers (${widget.reviewItems.length})',
              ),
            ),
            if (_showDetailedReview) ...[
              const SizedBox(height: 12),
              ...List.generate(widget.reviewItems.length, (i) {
                final item = widget.reviewItems[i];
                final isRight = item.isCorrect;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Q${i + 1}. ${item.questionText}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
                                ),
                              ),
                            ),
                            Icon(
                              isRight ? Icons.check_circle : Icons.cancel,
                              color: isRight ? Colors.green : Colors.red,
                            ),
                          ],
                        ),
                        if (item.questionUr.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                item.questionUr,
                                style: const TextStyle(
                                  height: 1.6,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          'Your Answer: ${item.selectedOptionText}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isRight
                                ? Colors.green.shade800
                                : Colors.red.shade800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Correct Answer: ${item.correctOptionText}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('Back to Home'),
            ),
          ),
          const AppSignatureFooter(),
        ],
      ),
    );
  }
}