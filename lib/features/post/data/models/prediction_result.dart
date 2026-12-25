class PredictionResult {
  final int index;
  final String label;
  final double confidence;
  final bool isManualOverride;

  const PredictionResult({
    required this.index,
    required this.label,
    required this.confidence,
    this.isManualOverride = false,
  });

  factory PredictionResult.fromMap(Map<String, dynamic> map) {
    return PredictionResult(
      index: map['index'] as int,
      label: (map['label'] as String).replaceAll(RegExp(r'^\d+\s*'), '').trim(),
      confidence: (map['confidence'] as num).toDouble(),
    );
  }

  bool get isBorderline => confidence >= 0.40 && confidence < 0.65;

  String get arabicLabel {
    switch (label.toLowerCase()) {
      case 'flood':
        return 'فيضان';
      case 'road':
        return 'تلف في الطريق';
      case 'trash':
        return 'قمامة';
      default:
        return label;
    }
  }

  String get englishLabel {
    switch (label.toLowerCase()) {
      case 'flood':
        return 'Flooding';
      case 'road':
        return 'Road Damage';
      case 'trash':
        return 'Trash';
      default:
        return label;
    }
  }

  String localizedLabel(bool isEnglish) =>
      isEnglish ? englishLabel : arabicLabel;

  String get confidencePercent =>
      '${(confidence * 100).toStringAsFixed(1)}%';
}
