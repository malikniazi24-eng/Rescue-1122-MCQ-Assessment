class AttemptReviewItem {
  final String questionText;
  final String questionUr;
  final List<String> options;
  final int? selectedIndex;
  final int correctIndex;

  const AttemptReviewItem({
    required this.questionText,
    this.questionUr = '',
    required this.options,
    required this.selectedIndex,
    required this.correctIndex,
  });

  bool get isCorrect => selectedIndex != null && selectedIndex == correctIndex;

  String get selectedOptionText {
    if (selectedIndex == null ||
        selectedIndex! < 0 ||
        selectedIndex! >= options.length) {
      return 'Not answered';
    }
    final letter = String.fromCharCode(65 + selectedIndex!);
    return '$letter) ${options[selectedIndex!]}';
  }

  String get correctOptionText {
    if (correctIndex < 0 || correctIndex >= options.length) {
      return 'N/A';
    }
    final letter = String.fromCharCode(65 + correctIndex);
    return '$letter) ${options[correctIndex]}';
  }
}