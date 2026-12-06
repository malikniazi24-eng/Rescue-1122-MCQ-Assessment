import 'dart:math';
import 'package:flutter/material.dart';
import 'attempt_review_model.dart';
import 'question_model.dart';
import 'result_screen.dart';
import 'services/firestore_question_service.dart';
import 'signature_footer.dart';

class ExamScreen extends StatefulWidget {
  final String? candidateEmail;
  final String? designation;

  const ExamScreen({
    super.key,
    this.candidateEmail,
    this.designation,
  });

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  static const int _questionsPerAttempt = 20;
  final FirestoreQuestionService _firestoreService = FirestoreQuestionService();

  List<Question> _questions = [];
  List<int?> _selectedAnswers = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentIndex = 0;
  int? _selectedOptionIndex;
  int _score = 0;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final designationCode = widget.designation?.trim();

    if (designationCode == null || designationCode.isEmpty) {
      if (mounted) {
        setState(() {
          _questions = [];
          _selectedAnswers = [];
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final cloudDocs =
          await _firestoreService.fetchByDesignation(designationCode);
      final cloudQuestions = <Question>[];

      for (final item in cloudDocs) {
        if (item.question.trim().isNotEmpty &&
            item.options.length >= 2 &&
            item.correctIndex >= 0 &&
            item.correctIndex < item.options.length) {
          cloudQuestions.add(
            Question(
              questionText: item.question,
              questionUr: item.questionUr,
              options: item.options,
              correctOptionIndex: item.correctIndex,
            ),
          );
        }
      }

      cloudQuestions.shuffle(Random());
      final attemptQuestions = cloudQuestions.length > _questionsPerAttempt
          ? cloudQuestions.sublist(0, _questionsPerAttempt)
          : cloudQuestions;

      if (mounted) {
        setState(() {
          _questions = attemptQuestions;
          _selectedAnswers = List<int?>.filled(attemptQuestions.length, null);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load questions from cloud: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _submitAnswer() {
    if (_selectedOptionIndex == null || _questions.isEmpty) return;

    final Question currentQuestion = _questions[_currentIndex];
    final int chosen = _selectedOptionIndex!;
    _selectedAnswers[_currentIndex] = chosen;

    if (chosen == currentQuestion.correctOptionIndex) {
      _score++;
    }

    if (_currentIndex + 1 < _questions.length) {
      setState(() {
        _currentIndex++;
        _selectedOptionIndex = _selectedAnswers[_currentIndex];
      });
    } else {
      final reviewItems = List<AttemptReviewItem>.generate(
        _questions.length,
        (index) {
          final q = _questions[index];
          return AttemptReviewItem(
            questionText: q.questionText,
            questionUr: q.questionUr,
            options: q.options,
            selectedIndex: _selectedAnswers[index],
            correctIndex: q.correctOptionIndex,
          );
        },
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            score: _score,
            totalQuestions: _questions.length,
            candidateEmail: widget.candidateEmail,
            designation: widget.designation,
            reviewItems: reviewItems,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = (widget.designation != null && widget.designation!.isNotEmpty)
        ? '${widget.designation} Exam'
        : 'Rescue 1122 Exam';

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(label)),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: Text(label)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(label)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              'No MCQs generated yet for ${widget.designation ?? "this designation"}.\n'
              'Please upload study material in the Admin Generator first.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final Question question = _questions[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '$label (${_currentIndex + 1}/${_questions.length})',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              question.questionText,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            if (question.questionUr.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    question.questionUr,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          height: 1.65,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            RadioGroup<int>(
              groupValue: _selectedOptionIndex,
              onChanged: (value) {
                setState(() {
                  _selectedOptionIndex = value;
                });
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(question.options.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: RadioListTile<int>(
                      value: index,
                      title: Text(question.options[index]),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _selectedOptionIndex == null ? null : _submitAnswer,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14.0),
                child: Text(
                  _currentIndex + 1 == _questions.length
                      ? 'Finish Exam'
                      : 'Next Question',
                ),
              ),
            ),
            const AppSignatureFooter(),
          ],
        ),
      ),
    );
  }
}