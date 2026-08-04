/// One claim the player judges true or false, with the verse that settles it.
class TrueFalseStatement {
  const TrueFalseStatement({
    required this.id,
    required this.statement,
    required this.isTrue,
    required this.explanation,
    this.reference,
  });

  final String id;
  final String statement;
  final bool isTrue;
  final String explanation;
  final String? reference;

  static TrueFalseStatement? tryFromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final statement = json['statement'];
    final isTrue = json['isTrue'];
    final explanation = json['explanation'];
    if (id is! String || statement is! String || isTrue is! bool || explanation is! String) {
      return null;
    }

    return TrueFalseStatement(
      id: id,
      statement: statement,
      isTrue: isTrue,
      explanation: explanation,
      reference: json['reference'] as String?,
    );
  }
}
