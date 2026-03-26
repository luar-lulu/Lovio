import '../../../shared/enums/calendar_event_type.dart';
import '../../../shared/models/calendar_event.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/list_collection.dart';
import '../../../shared/models/movie_item.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/models/recommendation_item.dart';
import '../../../shared/models/relationship.dart';
import 'home_dashboard.dart';

class GetHomeDashboardUseCase {
  const GetHomeDashboardUseCase();

  HomeDashboard execute({
    required Relationship relationship,
    required List<DiaryEntry> diaries,
    required List<MoodEntry> moods,
    required List<CalendarEvent> events,
    int trendDays = 7,
    List<MovieItem> movies = const [],
    List<RecommendationItem> recommendations = const [],
    List<ListCollection> collections = const [],
  }) {
    final collectionById = {
      for (final collection in collections) collection.id: collection,
    };
    final now = DateTime.now();
    final safeTrendDays = trendDays.clamp(7, 30);
    final recentDiaries = diaries.take(safeTrendDays).toList();
    final recentMoods = moods.take(safeTrendDays).toList();

    final positiveDiaryHits = recentDiaries
        .where(
          (entry) =>
              _containsAny(entry.content.toLowerCase(), const [
                'warm',
                'happy',
                'calm',
                'sweet',
                'love',
                'dinner',
                '温柔',
                '开心',
                '平静',
                '甜',
                '喜欢',
                '爱',
                '晚饭',
                '一起',
              ]) ||
              entry.tags.any(
                (tag) => _containsAny(tag.toLowerCase(), const [
                  'warm',
                  'happy',
                  'sweet',
                  'love',
                  '温暖',
                  '开心',
                  '甜',
                  '喜欢',
                ]),
              ),
        )
        .length;

    final positiveMoodHits = recentMoods
        .where((entry) => const ['happy', 'calm'].contains(entry.moodKey))
        .length;

    final negativeMoodHits = recentMoods
        .where((entry) => const ['emo', 'sad', 'angry'].contains(entry.moodKey))
        .length;

    final rawTemperature =
        0.55 +
        (positiveDiaryHits * 0.08) +
        (positiveMoodHits * 0.05) -
        (negativeMoodHits * 0.06);
    final temperature = rawTemperature.clamp(0.18, 0.96);

    final pinnedSweetMoments = recentDiaries
        .where((entry) => entry.isSweetMoment)
        .map((entry) => entry.content)
        .take(2)
        .toList();

    final detectedSweetMoments = recentDiaries
        .where(
          (entry) =>
              !entry.isSweetMoment &&
              (_containsAny(entry.content.toLowerCase(), const [
                    'warm',
                    'happy',
                    'sweet',
                    'love',
                    'dinner',
                    'movie',
                    '温柔',
                    '开心',
                    '甜',
                    '喜欢',
                    '爱',
                    '晚饭',
                    '电影',
                    '抱抱',
                  ]) ||
                  entry.tags.any(
                    (tag) => _containsAny(tag.toLowerCase(), const [
                      'warm',
                      'happy',
                      'sweet',
                      'love',
                      '温暖',
                      '开心',
                      '甜',
                      '喜欢',
                    ]),
                  )),
        )
        .map((entry) => entry.content)
        .take(2)
        .toList();

    final sweetMoments = [
      ...pinnedSweetMoments,
      ...detectedSweetMoments,
    ].take(2).toList();

    final summary = relationship.members.length < 2
        ? '邀请码 ${relationship.inviteCode} 已准备好，等 ta 加入后就能看到双人专属小洞察啦。'
        : temperature >= 0.7
        ? '最近互动很暖很稳，你们的关系甜度正在上扬～'
        : temperature >= 0.45
        ? '最近状态有起伏但整体不错，安排一次小约会会更加分。'
        : '最近有点小紧绷，下一次聊天记得慢一点、温柔一点。';

    final talkPrompt = negativeMoodHits > 0
        ? '最近有人情绪有点重，开场可以试试：“这两天你还好吗？”'
        : recentDiaries.isEmpty
        ? '最近还没什么记录，先来一次 5 分钟小聊天，会很有帮助。'
        : '正向信号不错，这周可以安排一个轻松的小活动。';

    final trendPoints = List.generate(safeTrendDays, (index) {
      final day = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: (safeTrendDays - 1) - index));
      final dayDiaries = diaries.where(
        (entry) => _isSameDay(entry.createdAt, day),
      );
      final dayMoods = moods.where((entry) => _isSameDay(entry.createdAt, day));
      final diaryCount = dayDiaries.length;
      final moodCount = dayMoods.length;
      var positiveHits = 0;
      var negativeHits = 0;

      var dayScore = 0.48;
      for (final diary in dayDiaries) {
        final value = diary.content.toLowerCase();
        if (_containsAny(value, const [
          'warm',
          'happy',
          'sweet',
          'love',
          'dinner',
          'movie',
          '温柔',
          '开心',
          '甜',
          '喜欢',
          '爱',
          '晚饭',
          '电影',
        ])) {
          dayScore += 0.14;
          positiveHits += 1;
        } else {
          dayScore += 0.04;
        }
      }

      for (final mood in dayMoods) {
        if (const ['happy', 'calm'].contains(mood.moodKey)) {
          dayScore += 0.1;
          positiveHits += 1;
        } else if (const ['emo', 'sad', 'angry'].contains(mood.moodKey)) {
          dayScore -= 0.12;
          negativeHits += 1;
        }
      }

      return HomeTrendPoint(
        label: '${day.month}/${day.day}',
        value: dayScore.clamp(0.15, 0.95),
        note: _trendNote(
          diaryCount: diaryCount,
          moodCount: moodCount,
          positiveHits: positiveHits,
          negativeHits: negativeHits,
        ),
      );
    });

    final rankedEvents = events.where((event) => event.daysUntil >= 0).toList()
      ..sort((left, right) => _scoreEvent(right).compareTo(_scoreEvent(left)));

    final upcomingEvents = rankedEvents.take(2).map((event) {
      final suffix = event.daysUntil == 0
          ? '今天'
          : event.daysUntil == 1
          ? '还有 1 天'
          : '还有 ${event.daysUntil} 天';
      return '${event.title} · $suffix';
    }).toList();

    final nextEvent = rankedEvents.isEmpty
        ? null
        : HomePlanSummary(
            id: rankedEvents.first.id,
            kind: HomePlanKind.event,
            title: rankedEvents.first.title,
            subtitle:
                '${_eventTypeLabel(rankedEvents.first)} · ${_daysText(rankedEvents.first.daysUntil)}',
            reason: _eventReason(rankedEvents.first),
            route: '/calendar/${rankedEvents.first.id}',
          );

    final rankedMovies =
        movies.where((item) => item.status.name == 'wishlist').toList()..sort(
          (left, right) => _scoreMovie(right).compareTo(_scoreMovie(left)),
        );

    final nextMovie = rankedMovies.isEmpty
        ? null
        : HomePlanSummary(
            id: rankedMovies.first.id,
            kind: HomePlanKind.movie,
            title: rankedMovies.first.title,
            subtitle: rankedMovies.first.reason?.trim().isNotEmpty == true
                ? '${collectionById[rankedMovies.first.collectionId]?.title ?? '电影清单'} · ${rankedMovies.first.reason!.trim()}'
                : '${collectionById[rankedMovies.first.collectionId]?.title ?? '电影清单'} · 这是一条轻松好执行的电影计划，本周就能安排。',
            reason: _movieReason(rankedMovies.first),
            route: '/lists?collectionId=${rankedMovies.first.collectionId}',
            collectionId: rankedMovies.first.collectionId,
            collectionTitle:
                collectionById[rankedMovies.first.collectionId]?.title,
          );

    final rankedRecommendations =
        recommendations.where((item) => item.status.name == 'wishlist').toList()
          ..sort(
            (left, right) => _scoreRecommendation(
              right,
            ).compareTo(_scoreRecommendation(left)),
          );

    final nextRecommendation = rankedRecommendations.isEmpty
        ? null
        : HomePlanSummary(
            id: rankedRecommendations.first.id,
            kind: HomePlanKind.recommendation,
            title: rankedRecommendations.first.title,
            subtitle:
                rankedRecommendations.first.reason?.trim().isNotEmpty == true
                ? '${collectionById[rankedRecommendations.first.collectionId]?.title ?? '种草餐厅'} · ${rankedRecommendations.first.reason!.trim()}'
                : '${collectionById[rankedRecommendations.first.collectionId]?.title ?? '种草餐厅'} · ${_recommendationFallback(rankedRecommendations.first)}',
            reason: _recommendationReason(rankedRecommendations.first),
            route:
                '/lists?collectionId=${rankedRecommendations.first.collectionId}',
            collectionId: rankedRecommendations.first.collectionId,
            collectionTitle:
                collectionById[rankedRecommendations.first.collectionId]?.title,
          );

    return HomeDashboard(
      temperature: temperature,
      summary: summary,
      sweetMoments: sweetMoments.isEmpty
          ? const ['写下一条双人日记吧，这里就会出现你们的第一条小甜蜜。']
          : sweetMoments,
      talkPrompt: talkPrompt,
      trendPoints: trendPoints,
      upcomingEvents: upcomingEvents,
      nextEvent: nextEvent,
      nextMovie: nextMovie,
      nextRecommendation: nextRecommendation,
    );
  }

  bool _containsAny(String value, List<String> needles) {
    return needles.any(value.contains);
  }

  bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  int _scoreEvent(CalendarEvent event) {
    final urgency = switch (event.daysUntil) {
      0 => 120,
      1 => 100,
      2 || 3 => 80,
      >= 4 && <= 14 => 50 - event.daysUntil,
      _ => 10 - event.daysUntil,
    };
    final sharedBonus = event.isShared ? 12 : 0;
    final reminderBonus = event.reminderEnabled ? 6 : 0;
    final typeBonus = switch (event.type) {
      CalendarEventType.anniversary => 12,
      CalendarEventType.birthday => 10,
      CalendarEventType.meetingDay => 8,
      CalendarEventType.custom => 4,
      CalendarEventType.period => 2,
    };
    return urgency + sharedBonus + reminderBonus + typeBonus;
  }

  int _scoreMovie(MovieItem item) {
    var score = 20;
    if (item.reason?.trim().isNotEmpty == true) score += 12;

    final ageInDays = DateTime.now().difference(item.createdAt).inDays;
    if (ageInDays <= 3) score += 18;
    if (ageInDays > 21) score -= 6;

    final title = item.title.toLowerCase();
    if (_containsAny(title, const ['night', 'love', 'sunrise', 'before'])) {
      score += 4;
    }
    return score;
  }

  int _scoreRecommendation(RecommendationItem item) {
    var score = item.category.name == 'restaurant' ? 26 : 22;
    if (item.reason?.trim().isNotEmpty == true) score += 12;

    final ageInDays = DateTime.now().difference(item.createdAt).inDays;
    if (ageInDays <= 7) score += 16;
    if (ageInDays > 30) score -= 8;

    return score;
  }

  String _eventTypeLabel(CalendarEvent event) {
    switch (event.type) {
      case CalendarEventType.anniversary:
        return '纪念日';
      case CalendarEventType.birthday:
        return '生日';
      case CalendarEventType.meetingDay:
        return '相识日';
      case CalendarEventType.period:
        return '生理期';
      case CalendarEventType.custom:
        return event.customTypeLabel ?? '新类型';
    }
  }

  String _daysText(int daysUntil) {
    if (daysUntil == 0) return '就是今天';
    if (daysUntil == 1) return '还有 1 天';
    return '还有 $daysUntil 天';
  }

  String _recommendationFallback(RecommendationItem item) {
    return item.category.name == 'restaurant'
        ? '这家更容易本周就安排成约会晚餐。'
        : '这是个稍大一点的计划，适合你们都空的时候去。';
  }

  String _eventReason(CalendarEvent event) {
    if (event.daysUntil == 0) {
      return '推荐理由：它就是今天，最容易马上行动。';
    }
    if (event.daysUntil <= 3) {
      return '推荐理由：它就在眼前，先安排它最省心。';
    }
    if (event.isShared && event.reminderEnabled) {
      return '推荐理由：你们俩都能看到，而且提醒已开启，不容易忘。';
    }
    return '推荐理由：这是你们日历里最近且有意义的日子。';
  }

  String _movieReason(MovieItem item) {
    final ageInDays = DateTime.now().difference(item.createdAt).inDays;
    if (item.reason?.trim().isNotEmpty == true && ageInDays <= 7) {
      return '推荐理由：刚加不久，而且理由清晰，适合马上安排。';
    }
    if (ageInDays <= 7) {
      return '推荐理由：这是最近的新点子，行动成本低。';
    }
    return '推荐理由：在待看队列里，它现在最值得先执行。';
  }

  String _recommendationReason(RecommendationItem item) {
    final ageInDays = DateTime.now().difference(item.createdAt).inDays;
    if (item.category.name == 'restaurant' && ageInDays <= 10) {
      return '推荐理由：近期的餐厅计划，比大行程更容易马上约起来。';
    }
    if (item.reason?.trim().isNotEmpty == true) {
      return '推荐理由：这条点子带了说明，你们会更容易达成一致。';
    }
    return '推荐理由：在当前清单里，它是最容易落地的一条。';
  }

  String _trendNote({
    required int diaryCount,
    required int moodCount,
    required int positiveHits,
    required int negativeHits,
  }) {
    if (diaryCount == 0 && moodCount == 0) {
      return '这天互动记录比较少，热度主要来自整体关系基线。';
    }
    if (positiveHits > negativeHits) {
      return '这天有 $positiveHits 个正向信号，热度被明显拉高了。';
    }
    if (negativeHits > positiveHits) {
      return '这天有 $negativeHits 个低落信号，热度稍微降了一点。';
    }
    return '这天有 $diaryCount 条记录、$moodCount 条心情，热度保持在中间偏稳。';
  }
}
