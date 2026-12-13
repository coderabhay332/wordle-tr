/// Turkish-aware case conversion. Dart's built-in conversions map
/// i -> I and I -> i, which is wrong for Turkish (i -> İ, I -> ı).
String turkishToUpper(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    switch (ch) {
      case 'i':
        buffer.write('İ');
        break;
      case 'ı':
        buffer.write('I');
        break;
      default:
        buffer.write(ch.toUpperCase());
    }
  }
  return buffer.toString();
}

String turkishToLower(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    switch (ch) {
      case 'İ':
        buffer.write('i');
        break;
      case 'I':
        buffer.write('ı');
        break;
      default:
        buffer.write(ch.toLowerCase());
    }
  }
  return buffer.toString();
}

const String englishAlphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/// Whether [letter] is a valid letter for the given alphabet.
bool isValidKeyboardLetter(String letter, {bool english = false}) {
  if (letter.length != 1) return false;
  if (english) return englishAlphabet.contains(letter);
  return 'ABCÇDEFGĞHIİJKLMNOÖPQRSŞTUÜVWXYZ'.contains(letter);
}
