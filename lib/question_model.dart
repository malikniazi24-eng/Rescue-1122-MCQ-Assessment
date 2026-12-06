class Question {
  final String questionText;
  final String questionUr;
  final List<String> options;
  final int correctOptionIndex;

  // Constructor: lets us create new Question objects easily
  Question({
    required this.questionText,
    this.questionUr = '',
    required this.options,
    required this.correctOptionIndex,
  });

  // Helper method: checks if the user's chosen option index is right
  bool isCorrect(int selectedIndex) {
    return selectedIndex == correctOptionIndex;
  }
}