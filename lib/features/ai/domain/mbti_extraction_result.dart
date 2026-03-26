class MbtiExtractionResult {
  const MbtiExtractionResult({
    required this.mbtiType,
    required this.ePercent,
    required this.nPercent,
    required this.tPercent,
    required this.jPercent,
    required this.confidence,
    required this.note,
  });

  final String mbtiType;
  final int ePercent;
  final int nPercent;
  final int tPercent;
  final int jPercent;
  final int confidence;
  final String note;
}
