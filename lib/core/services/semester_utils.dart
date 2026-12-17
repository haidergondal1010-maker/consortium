class SemesterUtils {
  static const _wordNumbers = <String, String>{
    'first': '1',
    'one': '1',
    'second': '2',
    'two': '2',
    'third': '3',
    'three': '3',
    'fourth': '4',
    'four': '4',
    'fifth': '5',
    'five': '5',
    'sixth': '6',
    'six': '6',
    'seventh': '7',
    'seven': '7',
    'eighth': '8',
    'eight': '8',
  };

  static String sessionKey(dynamic value) {
    final raw = (value ?? '').toString().trim().toLowerCase();
    if (raw.isEmpty)
    {
      return 'no_session';
    }
    return raw
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
  }

  static String key(dynamic value) {
    final raw = (value ?? '').toString().trim().toLowerCase();
    final digit = RegExp(r'\d+').firstMatch(raw)?.group(0);
    if (digit != null)
    {
      return int.tryParse(digit)?.toString() ?? digit;
    }
    for (final entry in _wordNumbers.entries) {
      if (RegExp('\\b${entry.key}\\b').hasMatch(raw)) {
        return entry.value;
      }
    }
    return raw.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }
}
