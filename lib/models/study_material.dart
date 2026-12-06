class StudyMaterial {
  static const int wordsPerMinute = 200;

  final String id;
  final String title;
  final String category;
  final String meta;
  final String content;

  const StudyMaterial({
    required this.id,
    required this.title,
    required this.category,
    required this.meta,
    required this.content,
  });

  /// Computes reading minutes from whitespace-delimited words at [wordsPerMinute].
  static int computeReadingMinutes(String content) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return 1;
    final wordCount = trimmed.split(RegExp(r'\s+')).length;
    final minutes = (wordCount / wordsPerMinute).ceil();
    return minutes < 1 ? 1 : minutes;
  }

  /// Builds standard material metadata (`"<Category> • <N> min • <Difficulty>"`).
  static String buildMeta({
    required String category,
    required String content,
    required String difficulty,
  }) {
    final minutes = computeReadingMinutes(content);
    return '$category • $minutes min • $difficulty';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'meta': meta,
        'content': content,
      };

  factory StudyMaterial.fromJson(Map<String, dynamic> json) => StudyMaterial(
        id: json['id'] as String,
        title: json['title'] as String,
        category: json['category'] as String,
        meta: json['meta'] as String,
        content: json['content'] as String,
      );
}
