class AiJudgeResult {
  const AiJudgeResult({
    required this.verdict,
    required this.mySideSummary,
    required this.partnerSideSummary,
    required this.gentleSuggestion,
    required this.reminder,
    required this.sourceModel,
  });

  final String verdict;
  final String mySideSummary;
  final String partnerSideSummary;
  final String gentleSuggestion;
  final String reminder;
  final String sourceModel;
}
