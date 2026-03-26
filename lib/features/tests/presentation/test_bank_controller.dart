import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/relationship.dart';
import '../../../shared/providers/app_providers.dart';
import '../data/relationship_test_catalog.dart';
import '../domain/relationship_test_models.dart';

const _completedTestsPrefsKey = 'tests.completed_relationship_tests';
const _customTestsPrefsKey = 'tests.custom_relationship_test_catalog';

final customRelationshipTestCatalogProvider =
    AsyncNotifierProvider<
      CustomRelationshipTestCatalogController,
      List<RelationshipTestDefinition>
    >(CustomRelationshipTestCatalogController.new);

final relationshipTestCatalogProvider =
    Provider<List<RelationshipTestDefinition>>((ref) {
      final custom = ref
          .watch(customRelationshipTestCatalogProvider)
          .valueOrNull;
      return [...relationshipTestCatalog, ...(custom ?? const [])];
    });

final completedRelationshipTestsProvider =
    AsyncNotifierProvider<TestBankController, List<CompletedRelationshipTest>>(
      TestBankController.new,
    );

final relationshipPortraitSnapshotProvider =
    FutureProvider<RelationshipPortraitSnapshot?>((ref) async {
      final relationship = await ref.watch(currentRelationshipProvider.future);
      if (relationship == null || relationship.members.length < 2) return null;

      final tests = await ref.watch(completedRelationshipTestsProvider.future);
      final diaries = await ref.watch(diaryEntriesProvider.future);
      final moods = await ref.watch(moodEntriesProvider.future);
      final whispers = await ref.watch(whisperEntriesProvider.future);
      final musicShares = await ref.watch(musicSharesProvider.future);
      final events = await ref.watch(calendarEventsProvider.future);

      final me = relationship.members.first;
      final partner = relationship.members[1];
      final dimensions = <String, _DimensionAccumulator>{};

      void addScore(String label, String memberId, double value) {
        final current = dimensions.putIfAbsent(
          label,
          () => _DimensionAccumulator(label: label),
        );
        if (memberId == me.userProfileId) {
          current.myScores.add(value);
        } else if (memberId == partner.userProfileId) {
          current.partnerScores.add(value);
        }
      }

      for (final result in tests) {
        for (final entry in result.dimensionScores.entries) {
          addScore(entry.key, result.respondentProfileId, entry.value);
        }
      }

      final interactionBoost =
          ((diaries.length * 0.04) +
                  (moods.length * 0.03) +
                  (whispers.length * 0.05) +
                  (musicShares.length * 0.03) +
                  (events.length * 0.02))
              .clamp(0.0, 0.35);

      const fallbackLabels = ['共情力', '表达欲', '逻辑性', '亲密主动', '边界感'];
      for (final label in fallbackLabels) {
        final accumulator = dimensions.putIfAbsent(
          label,
          () => _DimensionAccumulator(label: label),
        );
        if (accumulator.myScores.isEmpty) {
          accumulator.myScores.add(
            _fallbackScore(label, diaries.length, moods.length),
          );
        }
        if (accumulator.partnerScores.isEmpty) {
          accumulator.partnerScores.add(
            _fallbackScore(
              label,
              whispers.length + musicShares.length,
              events.length,
            ),
          );
        }
      }

      final points = dimensions.values.map((item) {
        final myBase = item.myAverage;
        final partnerBase = item.partnerAverage;
        return PortraitDimensionPoint(
          label: item.label,
          myScore: (myBase + interactionBoost).clamp(0.15, 1.0),
          partnerScore: (partnerBase + (interactionBoost * 0.8)).clamp(
            0.15,
            1.0,
          ),
        );
      }).toList()..sort((left, right) => left.label.compareTo(right.label));

      final fit = points.isEmpty
          ? 68
          : points
                    .map((item) => 1 - (item.myScore - item.partnerScore).abs())
                    .reduce((a, b) => a + b) /
                points.length;
      final fitScore = (fit * 100).round().clamp(48, 98);
      final resonanceScore = points.isEmpty
          ? 66
          : (points
                        .map((item) => ((item.myScore + item.partnerScore) / 2))
                        .reduce((a, b) => a + b) /
                    points.length *
                    100)
                .round()
                .clamp(45, 98);
      final recentChangeValue = _calculateRecentChange(
        diaries: diaries.length,
        moods: moods.length,
        whispers: whispers.length,
        musicShares: musicShares.length,
        events: events.length,
        tests: tests,
      );
      final recentChangeLabel = _describeRecentChange(recentChangeValue);
      final topResonancePoint = points.isEmpty
          ? null
          : points.reduce((left, right) {
              final leftScore = (left.myScore + left.partnerScore) / 2;
              final rightScore = (right.myScore + right.partnerScore) / 2;
              return leftScore >= rightScore ? left : right;
            });
      final topGapPoint = points.isEmpty
          ? null
          : points.reduce((left, right) {
              final leftGap = (left.myScore - left.partnerScore).abs();
              final rightGap = (right.myScore - right.partnerScore).abs();
              return leftGap >= rightGap ? left : right;
            });
      final quickInsight = _buildQuickInsight(
        meNickname: me.nickname,
        partnerNickname: partner.nickname,
        topGapPoint: topGapPoint,
      );

      final factors = <String>[
        '最近 ${diaries.length + whispers.length + musicShares.length} 条互动记录被纳入画像',
        '已完成 ${tests.length} 份测试，会一起影响维度判断',
        '关系天数 ${relationship.relationshipDays} 天，也会影响稳定度和协同感',
      ];

      return RelationshipPortraitSnapshot(
        myNickname: me.nickname,
        partnerNickname: partner.nickname,
        fitScore: fitScore,
        dimensions: points,
        factors: factors,
        recentChangeLabel: recentChangeLabel,
        recentChangeValue: recentChangeValue,
        summary: _buildPortraitSummary(
          fitScore: fitScore,
          recentChangeLabel: recentChangeLabel,
          tests: tests,
          relationship: relationship,
        ),
        resonanceScore: resonanceScore,
        resonanceSummary: _buildResonanceSummary(
          topResonancePoint: topResonancePoint,
          relationshipDays: relationship.relationshipDays,
        ),
        differenceSummary: _buildDifferenceSummary(
          topGapPoint: topGapPoint,
          meNickname: me.nickname,
          partnerNickname: partner.nickname,
        ),
        quickInsight: quickInsight,
      );
    });

class TestBankController
    extends AsyncNotifier<List<CompletedRelationshipTest>> {
  @override
  Future<List<CompletedRelationshipTest>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_completedTestsPrefsKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map(
          (item) =>
              CompletedRelationshipTest.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> submitResult({
    required RelationshipTestDefinition definition,
    required String respondentProfileId,
    required String respondentNickname,
    required List<RelationshipTestOption> answers,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final next = [...state.valueOrNull ?? await future];
      final scores = _normalizeScores(definition, answers);
      next.removeWhere(
        (item) =>
            item.testId == definition.id &&
            item.respondentProfileId == respondentProfileId,
      );
      next.add(
        CompletedRelationshipTest(
          testId: definition.id,
          testTitle: definition.title,
          respondentProfileId: respondentProfileId,
          respondentNickname: respondentNickname,
          completedAt: DateTime.now(),
          dimensionScores: scores,
        ),
      );
      await _persist(next);
      ref.invalidate(relationshipPortraitSnapshotProvider);
      ref.invalidate(aiHomeInsightProvider);
      return next;
    });
  }

  Future<void> submitManualDimensionScores({
    required RelationshipTestDefinition definition,
    required String respondentProfileId,
    required String respondentNickname,
    required Map<String, double> dimensionScores,
    DateTime? completedAt,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final next = [...state.valueOrNull ?? await future];
      final normalized = <String, double>{
        for (final dimension in definition.dimensions)
          dimension: (dimensionScores[dimension] ?? 0.5).clamp(0.0, 1.0),
      };
      next.removeWhere(
        (item) =>
            item.testId == definition.id &&
            item.respondentProfileId == respondentProfileId,
      );
      next.add(
        CompletedRelationshipTest(
          testId: definition.id,
          testTitle: definition.title,
          respondentProfileId: respondentProfileId,
          respondentNickname: respondentNickname,
          completedAt: completedAt ?? DateTime.now(),
          dimensionScores: normalized,
        ),
      );
      await _persist(next);
      ref.invalidate(relationshipPortraitSnapshotProvider);
      ref.invalidate(aiHomeInsightProvider);
      return next;
    });
  }

  Future<void> replaceFromImport(
    List<CompletedRelationshipTest> imported,
  ) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final current = [...(state.valueOrNull ?? await future)];
      for (final item in imported) {
        current.removeWhere(
          (it) =>
              it.testId == item.testId &&
              it.respondentProfileId == item.respondentProfileId,
        );
        current.add(item);
      }
      current.sort((a, b) => b.completedAt.compareTo(a.completedAt));
      await _persist(current);
      ref.invalidate(relationshipPortraitSnapshotProvider);
      ref.invalidate(aiHomeInsightProvider);
      return current;
    });
  }

  Map<String, double> _normalizeScores(
    RelationshipTestDefinition definition,
    List<RelationshipTestOption> answers,
  ) {
    final totals = <String, double>{
      for (final dimension in definition.dimensions) dimension: 0,
    };
    for (final answer in answers) {
      for (final entry in answer.weights.entries) {
        totals.update(
          entry.key,
          (value) => value + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }

    final max = totals.values.fold<double>(
      0,
      (max, value) => value > max ? value : max,
    );
    if (max <= 0) {
      return {for (final key in totals.keys) key: 0.5};
    }
    return totals.map(
      (key, value) => MapEntry(key, (value / max).clamp(0.0, 1.0)),
    );
  }

  Future<void> _persist(List<CompletedRelationshipTest> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _completedTestsPrefsKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }
}

class CustomRelationshipTestCatalogController
    extends AsyncNotifier<List<RelationshipTestDefinition>> {
  @override
  Future<List<RelationshipTestDefinition>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customTestsPrefsKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map(
          (item) =>
              RelationshipTestDefinition.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> addCustomBank({
    required String title,
    required String subtitle,
    required String description,
    required List<String> dimensions,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final current = [...(state.valueOrNull ?? await future)];
      final cleanedDimensions = dimensions
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
      final finalDimensions = cleanedDimensions.isEmpty
          ? const ['沟通感受', '相处节奏', '安全感', '默契度']
          : cleanedDimensions;
      final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
      current.add(
        RelationshipTestDefinition(
          id: id,
          title: title.trim(),
          subtitle: subtitle.trim().isEmpty ? '自定义题库' : subtitle.trim(),
          description: description.trim().isEmpty
              ? '这是一份你们自定义的关系测试，可以按你们自己的节奏补充题目。'
              : description.trim(),
          dimensions: finalDimensions,
          questions: _defaultQuestions(finalDimensions),
        ),
      );
      await _persist(current);
      return current;
    });
  }

  Future<void> _persist(List<RelationshipTestDefinition> list) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(list.map((item) => item.toJson()).toList());
    await prefs.setString(_customTestsPrefsKey, raw);
  }

  List<RelationshipTestQuestion> _defaultQuestions(List<String> dimensions) {
    final primary = dimensions.first;
    final secondary = dimensions.length > 1 ? dimensions[1] : dimensions.first;
    final tertiary = dimensions.length > 2 ? dimensions[2] : dimensions.first;
    return [
      RelationshipTestQuestion(
        prompt: '最近一次小分歧里，你更希望对方先做什么？',
        options: [
          RelationshipTestOption(label: '先安抚情绪，再讨论问题', weights: {primary: 1}),
          RelationshipTestOption(label: '先把事实说清楚', weights: {secondary: 1}),
          RelationshipTestOption(label: '先给我一点时间沉淀', weights: {tertiary: 1}),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你最容易因为哪种细节感到被爱？',
        options: [
          RelationshipTestOption(label: '记得我的习惯', weights: {primary: 1}),
          RelationshipTestOption(label: '有计划地安排约会', weights: {secondary: 1}),
          RelationshipTestOption(label: '在我状态低落时陪着我', weights: {tertiary: 1}),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更喜欢怎样的沟通节奏？',
        options: [
          RelationshipTestOption(label: '想到就说，及时沟通', weights: {primary: 1}),
          RelationshipTestOption(label: '固定时间深入聊一次', weights: {secondary: 1}),
          RelationshipTestOption(label: '轻松聊天+关键点再认真聊', weights: {tertiary: 1}),
        ],
      ),
    ];
  }
}

String _buildQuickInsight({
  required String meNickname,
  required String partnerNickname,
  required PortraitDimensionPoint? topGapPoint,
}) {
  if (topGapPoint == null) {
    return '你们最近互动还不够多，先做几份测试会更容易看出默契轮廓。';
  }
  final meHigher = topGapPoint.myScore >= topGapPoint.partnerScore;
  final leftName = meHigher ? meNickname : partnerNickname;
  final rightName = meHigher ? partnerNickname : meNickname;
  return '$leftName 在${topGapPoint.label}上更突出，$rightName 在这个维度更温和，聊天时记得互相翻译一下彼此的表达方式。';
}

String _buildResonanceSummary({
  required PortraitDimensionPoint? topResonancePoint,
  required int relationshipDays,
}) {
  if (topResonancePoint == null) {
    return '共鸣线索还在积累中。先保持记录频率，模型会更快抓住你们的同步点。';
  }
  final score =
      (((topResonancePoint.myScore + topResonancePoint.partnerScore) / 2) * 100)
          .round();
  return '你们在「${topResonancePoint.label}」维度最同步，当前共鸣指数约 $score 分。结合 $relationshipDays 天关系节奏，这条线是你们稳定升温的主引擎。';
}

String _buildDifferenceSummary({
  required PortraitDimensionPoint? topGapPoint,
  required String meNickname,
  required String partnerNickname,
}) {
  if (topGapPoint == null) {
    return '差异面板还在准备中。先补一些双人测试，差异提醒会更准确。';
  }
  final meHigher = topGapPoint.myScore >= topGapPoint.partnerScore;
  final highName = meHigher ? meNickname : partnerNickname;
  final lowName = meHigher ? partnerNickname : meNickname;
  final gap = ((topGapPoint.myScore - topGapPoint.partnerScore).abs() * 100)
      .round();
  return '当前最大差异在「${topGapPoint.label}」，约有 $gap 分落差。$highName 倾向主动推进，$lowName 更偏向慢热确认，建议先对齐节奏再讨论结论。';
}

int _calculateRecentChange({
  required int diaries,
  required int moods,
  required int whispers,
  required int musicShares,
  required int events,
  required List<CompletedRelationshipTest> tests,
}) {
  final now = DateTime.now();
  final recentTests = tests
      .where((item) => now.difference(item.completedAt).inDays <= 14)
      .length;
  final signalScore =
      (diaries * 2) +
      moods +
      (whispers * 2) +
      musicShares +
      events +
      (recentTests * 3);
  return ((signalScore / 4).round()).clamp(-12, 18);
}

String _describeRecentChange(int value) {
  if (value >= 10) return '这两周明显升温';
  if (value >= 5) return '这两周在慢慢升温';
  if (value >= 2) return '最近状态有一点变甜';
  if (value <= -8) return '最近需要补一点连接感';
  if (value <= -4) return '最近节奏有点散，要记得拉回彼此';
  return '最近整体比较稳定';
}

String _buildPortraitSummary({
  required int fitScore,
  required String recentChangeLabel,
  required List<CompletedRelationshipTest> tests,
  required Relationship relationship,
}) {
  final finishedCount = tests.length;
  if (finishedCount == 0) {
    return '当前契合度 $fitScore 分，先做几份测试，画像会更快从“模糊轮廓”变成“清晰小传”。';
  }
  return '当前契合度 $fitScore 分。你们已经一起完成了 $finishedCount 份测试，结合 ${relationship.relationshipDays} 天相处记录来看，$recentChangeLabel。';
}

double _fallbackScore(String label, int primarySeed, int secondarySeed) {
  switch (label) {
    case '共情力':
      return (0.45 + (primarySeed * 0.02)).clamp(0.2, 0.95);
    case '表达欲':
      return (0.35 + (primarySeed * 0.015) + (secondarySeed * 0.01)).clamp(
        0.2,
        0.92,
      );
    case '逻辑性':
      return (0.5 + (secondarySeed * 0.012)).clamp(0.2, 0.9);
    case '亲密主动':
      return (0.32 + (primarySeed * 0.018)).clamp(0.2, 0.94);
    case '边界感':
      return (0.4 + (secondarySeed * 0.02)).clamp(0.2, 0.9);
    default:
      return 0.5;
  }
}

class _DimensionAccumulator {
  _DimensionAccumulator({required this.label});

  final String label;
  final List<double> myScores = [];
  final List<double> partnerScores = [];

  double get myAverage => myScores.isEmpty
      ? 0.5
      : myScores.reduce((a, b) => a + b) / myScores.length;
  double get partnerAverage => partnerScores.isEmpty
      ? 0.5
      : partnerScores.reduce((a, b) => a + b) / partnerScores.length;
}
