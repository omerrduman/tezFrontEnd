class Helpers {
  static bool isValidUrl(String? input) {
    if (input == null) return false;
    final s = input.trim();
    if (s.isEmpty) return false;
    final uri = Uri.tryParse(s);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static String extractDomain(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return '';
    final host = uri.host.toLowerCase();
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  static String extractRegistrableDomain(String urlOrHost) {
    final uri = urlOrHost.contains('://') ? Uri.tryParse(urlOrHost) : null;
    final rawHost = (uri?.host ?? urlOrHost).toLowerCase().trim();
    if (rawHost.isEmpty) return '';

    var h = rawHost.replaceFirst(RegExp(r'^(www|m|amp)\.'), '');
    final parts = h.split('.');
    if (parts.length <= 2) return h;

    final last = parts.last;
    final last2 = parts[parts.length - 2];
    final isTrSecondLevel = last == 'tr' &&
        ['com', 'org', 'gov', 'edu', 'net', 'bel', 'tsk', 'pol']
            .contains(last2);

    if (isTrSecondLevel && parts.length >= 3) {
      final sld = parts[parts.length - 3];
      return '$sld.$last2.$last';
    } else {
      final sld = parts[parts.length - 2];
      return '$sld.$last';
    }
  }

  static String cleanText(String? htmlOrText) {
    if (htmlOrText == null || htmlOrText.isEmpty) return '';
    return htmlOrText
        .replaceAll(RegExp(r'<script[\s\S]*?</script>', multiLine: true), ' ')
        .replaceAll(RegExp(r'<style[\s\S]*?</style>', multiLine: true), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'&[a-zA-Z#0-9]+;'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static double clickbaitScore(String text) {
    if (text.isEmpty) return 0.5;

    final lower = text.toLowerCase();
    const phrases = [
      'son dakika',
      'şok',
      'şoke',
      'inanamayacaksınız',
      'skandal',
      'flaş',
    ];

    int hits = 0;
    for (final p in phrases) {
      if (lower.contains(p)) hits++;
    }
    if (RegExp(r'!!!+').hasMatch(lower)) hits++;
    if (RegExp(r'\?\?+').hasMatch(lower)) hits++;

    final capsRatio = _capsRatio(text);
    final punctRatio = _punctRatio(text);

    double score = 0.0;
    if (hits > 0) score += 0.4;
    if (capsRatio > 0.30) score += 0.3;
    if (punctRatio > 0.08) score += 0.3;

    return score > 1.0 ? 1.0 : score;
  }

  static double _capsRatio(String s) {
    final letters = RegExp(r'[A-Za-zĞÜŞİÖÇğüşiöç]');
    int total = 0, caps = 0;
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      if (letters.hasMatch(ch)) {
        total++;
        if (ch.toUpperCase() == ch && ch.toLowerCase() != ch) caps++;
      }
    }
    return total == 0 ? 0.0 : caps / total;
  }

  static double _punctRatio(String s) {
    if (s.isEmpty) return 0.0;
    final punct = RegExp(r'[!\?]');
    int count = 0;
    for (var i = 0; i < s.length; i++) {
      if (punct.hasMatch(s[i])) count++;
    }
    return count / s.length;
  }

  static double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
}
