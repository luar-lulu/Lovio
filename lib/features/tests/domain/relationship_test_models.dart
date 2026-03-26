class RelationshipTestDefinition {
  const RelationshipTestDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.dimensions,
    required this.questions,
    this.externalUrl,
  });

  final String id;
  final String title;
  final String subtitle;
  final String description;
  final List<String> dimensions;
  final List<RelationshipTestQuestion> questions;
  final String? externalUrl;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'description': description,
      'dimensions': dimensions,
      'questions': questions.map((item) => item.toJson()).toList(),
      'externalUrl': externalUrl,
    };
  }

  factory RelationshipTestDefinition.fromJson(Map<String, dynamic> json) {
    return RelationshipTestDefinition(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      description: json['description'] as String,
      dimensions: (json['dimensions'] as List<dynamic>)
          .map((item) => item.toString())
          .toList(),
      questions: (json['questions'] as List<dynamic>)
          .map(
            (item) =>
                RelationshipTestQuestion.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      externalUrl: json['externalUrl'] as String?,
    );
  }
}

class RelationshipTestQuestion {
  const RelationshipTestQuestion({required this.prompt, required this.options});

  final String prompt;
  final List<RelationshipTestOption> options;

  Map<String, dynamic> toJson() {
    return {
      'prompt': prompt,
      'options': options.map((item) => item.toJson()).toList(),
    };
  }

  factory RelationshipTestQuestion.fromJson(Map<String, dynamic> json) {
    return RelationshipTestQuestion(
      prompt: json['prompt'] as String,
      options: (json['options'] as List<dynamic>)
          .map(
            (item) =>
                RelationshipTestOption.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class RelationshipTestOption {
  const RelationshipTestOption({required this.label, required this.weights});

  final String label;
  final Map<String, double> weights;

  Map<String, dynamic> toJson() {
    return {'label': label, 'weights': weights};
  }

  factory RelationshipTestOption.fromJson(Map<String, dynamic> json) {
    return RelationshipTestOption(
      label: json['label'] as String,
      weights: (json['weights'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
    );
  }
}

class CompletedRelationshipTest {
  const CompletedRelationshipTest({
    required this.testId,
    required this.testTitle,
    required this.respondentProfileId,
    required this.respondentNickname,
    required this.completedAt,
    required this.dimensionScores,
  });

  final String testId;
  final String testTitle;
  final String respondentProfileId;
  final String respondentNickname;
  final DateTime completedAt;
  final Map<String, double> dimensionScores;

  Map<String, dynamic> toJson() {
    return {
      'testId': testId,
      'testTitle': testTitle,
      'respondentProfileId': respondentProfileId,
      'respondentNickname': respondentNickname,
      'completedAt': completedAt.toIso8601String(),
      'dimensionScores': dimensionScores,
    };
  }

  factory CompletedRelationshipTest.fromJson(Map<String, dynamic> json) {
    return CompletedRelationshipTest(
      testId: json['testId'] as String,
      testTitle: json['testTitle'] as String,
      respondentProfileId: json['respondentProfileId'] as String,
      respondentNickname: json['respondentNickname'] as String,
      completedAt: DateTime.parse(json['completedAt'] as String),
      dimensionScores: (json['dimensionScores'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
    );
  }
}

class PortraitDimensionPoint {
  const PortraitDimensionPoint({
    required this.label,
    required this.myScore,
    required this.partnerScore,
  });

  final String label;
  final double myScore;
  final double partnerScore;
}

class RelationshipPortraitSnapshot {
  const RelationshipPortraitSnapshot({
    required this.myNickname,
    required this.partnerNickname,
    required this.fitScore,
    required this.dimensions,
    required this.factors,
    required this.recentChangeLabel,
    required this.recentChangeValue,
    required this.summary,
    required this.resonanceScore,
    required this.resonanceSummary,
    required this.differenceSummary,
    required this.quickInsight,
  });

  final String myNickname;
  final String partnerNickname;
  final int fitScore;
  final List<PortraitDimensionPoint> dimensions;
  final List<String> factors;
  final String recentChangeLabel;
  final int recentChangeValue;
  final String summary;
  final int resonanceScore;
  final String resonanceSummary;
  final String differenceSummary;
  final String quickInsight;
}
