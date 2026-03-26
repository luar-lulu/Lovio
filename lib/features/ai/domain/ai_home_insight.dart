class AiHomeInsight {
  const AiHomeInsight({
    required this.relationshipPortrait,
    required this.summary,
    required this.sweetMoments,
    required this.talkPrompt,
    required this.compatibilityAnalysis,
    required this.compatibilitySuggestions,
    required this.sourceModel,
  });

  final String relationshipPortrait;
  final String summary;
  final List<String> sweetMoments;
  final String talkPrompt;
  final String compatibilityAnalysis;
  final List<String> compatibilitySuggestions;
  final String sourceModel;
}
