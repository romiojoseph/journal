class TextUtils {
  TextUtils._();

  static final RegExp _whitespace = RegExp(r'\s+');

  static int wordCount(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? 0 : trimmed.split(_whitespace).length;
  }
}
