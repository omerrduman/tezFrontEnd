class AnalyzeResult {
  final String url;
  final String domain;
  final String text;
  final double textScore;
  final double domainScore;
  final double combinedReliability;
  final String label;

  AnalyzeResult({
    required this.url,
    required this.domain,
    required this.text,
    required this.textScore,
    required this.domainScore,
    required this.combinedReliability,
    required this.label,
  });

  // Gelen veriyi güvenli bir şekilde okuyan "fromJson"
  factory AnalyzeResult.fromJson(Map<String, dynamic> json) {

    // Yardımcı fonksiyon: Sayıyı güvenli şekilde double'a çevirir
    double toDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is int) return val.toDouble();
      if (val is double) return val;
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }

    return AnalyzeResult(
      url: json['url']?.toString() ?? '',
      domain: json['domain']?.toString() ?? '',

      // text null gelirse boş string yap
      text: json['text']?.toString() ?? 'Başlık alınamadı',

      // Sayıları güvenli çevir
      textScore: toDouble(json['textScore']),
      domainScore: toDouble(json['domainScore']),
      combinedReliability: toDouble(json['combinedReliability']),

      label: json['label']?.toString() ?? 'BİLİNMİYOR',
    );
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    'domain': domain,
    'text': text,
    'textScore': textScore,
    'domainScore': domainScore,
    'combinedReliability': combinedReliability,
    'label': label,
  };
}