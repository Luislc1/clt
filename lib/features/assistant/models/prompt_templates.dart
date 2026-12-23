class PromptTemplates {
  const PromptTemplates({this.system, this.input, this.output});

  final String? system;
  final String? input;
  final String? output;

  bool get isDefault => system == null && input == null && output == null;

  static const none = PromptTemplates();
}
