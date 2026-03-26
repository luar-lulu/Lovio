import 'dart:convert';
import 'dart:io';

import '../../../shared/models/calendar_event.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/music_share.dart';
import '../../../shared/models/mood_entry.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/user_profile.dart';
import '../../../shared/models/whisper_entry.dart';
import '../domain/ai_gateway_settings.dart';
import '../domain/ai_home_insight.dart';
import '../domain/ai_judge_result.dart';
import '../domain/mbti_extraction_result.dart';
import '../domain/relationship_ai_repository.dart';

class OpenAiCompatibleAiRepository implements RelationshipAiRepository {
  const OpenAiCompatibleAiRepository({required this.settings});

  final AiGatewaySettings settings;

  @override
  Future<AiHomeInsight> generateHomeInsight({
    required UserProfile profile,
    required Relationship relationship,
    required List<DiaryEntry> diaries,
    required List<MoodEntry> moods,
    required List<WhisperEntry> whispers,
    required List<MusicShare> musicShares,
    required List<CalendarEvent> events,
    required List<String> testSnapshots,
  }) async {
    final payload = {
      'model': settings.model,
      'reasoning': {'effort': 'low'},
      'input': [
        {
          'role': 'system',
          'content': [
            {
              'type': 'input_text',
              'text':
                  '你是一个温柔但克制的情侣关系观察助手。'
                  '你的任务是根据双方最近的记录，输出一个简洁、具体、不说教的中文 JSON。'
                  '不要夸张，不要编造不存在的事件，不要使用医学、心理诊断口吻。'
                  '输出必须是合法 JSON，只能包含以下字段：'
                  'relationship_portrait:string, summary:string, sweet_moments:string[], talk_prompt:string, compatibility_analysis:string, compatibility_suggestions:string[]。',
            },
          ],
        },
        {
          'role': 'user',
          'content': [
            {
              'type': 'input_text',
              'text': _buildUserPrompt(
                profile: profile,
                relationship: relationship,
                diaries: diaries,
                moods: moods,
                whispers: whispers,
                musicShares: musicShares,
                events: events,
                testSnapshots: testSnapshots,
              ),
            },
          ],
        },
      ],
      'text': {
        'format': {
          'type': 'json_schema',
          'name': 'sweet_relationship_home_insight',
          'strict': true,
          'schema': {
            'type': 'object',
            'properties': {
              'relationship_portrait': {'type': 'string'},
              'summary': {'type': 'string'},
              'sweet_moments': {
                'type': 'array',
                'items': {'type': 'string'},
              },
              'talk_prompt': {'type': 'string'},
              'compatibility_analysis': {'type': 'string'},
              'compatibility_suggestions': {
                'type': 'array',
                'items': {'type': 'string'},
              },
            },
            'required': [
              'relationship_portrait',
              'summary',
              'sweet_moments',
              'talk_prompt',
              'compatibility_analysis',
              'compatibility_suggestions',
            ],
            'additionalProperties': false,
          },
        },
      },
    };

    final responseBody = await _postJson(_endpoint('/responses'), payload);
    final text = _extractOutputText(responseBody);
    final json = jsonDecode(text) as Map<String, dynamic>;

    return AiHomeInsight(
      relationshipPortrait: json['relationship_portrait'] as String,
      summary: json['summary'] as String,
      sweetMoments: ((json['sweet_moments'] as List?) ?? const [])
          .whereType<String>()
          .toList(),
      talkPrompt: json['talk_prompt'] as String,
      compatibilityAnalysis: json['compatibility_analysis'] as String,
      compatibilitySuggestions:
          ((json['compatibility_suggestions'] as List?) ?? const [])
              .whereType<String>()
              .toList(),
      sourceModel: settings.model,
    );
  }

  @override
  Future<AiJudgeResult> judgeRelationshipMoment({
    required String topic,
    String? myView,
    String? partnerView,
    String? imageContext,
    String? voiceContext,
    List<AiJudgeImage>? images,
    AiJudgeAudio? audio,
  }) async {
    final userContent = <Map<String, dynamic>>[
      {
        'type': 'input_text',
        'text':
            '''
当前事情：
$topic

我的版本：
${myView?.trim().isNotEmpty == true ? myView!.trim() : '未填写'}

对方版本：
${partnerView?.trim().isNotEmpty == true ? partnerView!.trim() : '未填写'}

图片补充：
${imageContext?.trim().isNotEmpty == true ? imageContext!.trim() : '未填写'}

语音转文字补充：
${voiceContext?.trim().isNotEmpty == true ? voiceContext!.trim() : '未填写'}

输出要求：
1. verdict 用一句很短的话总结当前矛盾核心，不要说教。
2. my_side_summary 和 partner_side_summary 都要有同理心，控制在 30 字内。
3. gentle_suggestion 给出一个下一步能执行的沟通动作。
4. reminder 给一句短提醒，帮助用户别把话说重。
''',
      },
    ];

    for (final image in images ?? const <AiJudgeImage>[]) {
      if (image.bytes.isEmpty) continue;
      userContent.add({
        'type': 'input_image',
        'image_url':
            'data:${image.mimeType};base64,${base64Encode(image.bytes)}',
      });
    }

    if (audio != null && audio.bytes.isNotEmpty) {
      final normalized = audio.format.toLowerCase();
      final format = switch (normalized) {
        'mpeg' => 'mp3',
        'm4a' => 'm4a',
        'aac' => 'aac',
        'wav' => 'wav',
        'mp3' => 'mp3',
        _ => 'mp3',
      };
      userContent.add({
        'type': 'input_audio',
        'input_audio': {'data': base64Encode(audio.bytes), 'format': format},
      });
      if (audio.fileName?.trim().isNotEmpty == true) {
        userContent.add({
          'type': 'input_text',
          'text': '补充语音文件名：${audio.fileName!.trim()}',
        });
      }
    }

    final payload = {
      'model': settings.model,
      'reasoning': {'effort': 'low'},
      'input': [
        {
          'role': 'system',
          'content': [
            {
              'type': 'input_text',
              'text':
                  '你是一个温柔、克制、不站队的情侣沟通助手。'
                  '你要根据用户描述，输出一份帮助双方冷静对话的中文 JSON。'
                  '不要做法律、医疗、心理诊断，不要煽动分手，不要偏袒任何一方。'
                  '输出必须是合法 JSON，只能包含以下字段：'
                  'verdict:string, my_side_summary:string, partner_side_summary:string, gentle_suggestion:string, reminder:string。',
            },
          ],
        },
        {'role': 'user', 'content': userContent},
      ],
      'text': {
        'format': {
          'type': 'json_schema',
          'name': 'sweet_relationship_ai_judge',
          'strict': true,
          'schema': {
            'type': 'object',
            'properties': {
              'verdict': {'type': 'string'},
              'my_side_summary': {'type': 'string'},
              'partner_side_summary': {'type': 'string'},
              'gentle_suggestion': {'type': 'string'},
              'reminder': {'type': 'string'},
            },
            'required': [
              'verdict',
              'my_side_summary',
              'partner_side_summary',
              'gentle_suggestion',
              'reminder',
            ],
            'additionalProperties': false,
          },
        },
      },
    };

    Map<String, dynamic> responseBody;
    try {
      responseBody = await _postJson(_endpoint('/responses'), payload);
    } catch (error) {
      final hasMedia =
          (images?.isNotEmpty ?? false) ||
          (audio != null && audio.bytes.isNotEmpty);
      if (!hasMedia) rethrow;

      final fallbackText = [
        '多模态解析失败，回退为文字分析。',
        if (images?.isNotEmpty == true)
          '图片文件：${images!.map((item) => item.fileName ?? '未命名').join('、')}',
        if (audio != null) '语音文件：${audio.fileName ?? '未命名'}',
      ].join('\n');

      final fallbackPayload = {
        ...payload,
        'input': [
          ...(payload['input'] as List).take(1),
          {
            'role': 'user',
            'content': [
              userContent.first,
              {'type': 'input_text', 'text': fallbackText},
            ],
          },
        ],
      };
      responseBody = await _postJson(_endpoint('/responses'), fallbackPayload);
    }
    final text = _extractOutputText(responseBody);
    final json = jsonDecode(text) as Map<String, dynamic>;

    return AiJudgeResult(
      verdict: json['verdict'] as String,
      mySideSummary: json['my_side_summary'] as String,
      partnerSideSummary: json['partner_side_summary'] as String,
      gentleSuggestion: json['gentle_suggestion'] as String,
      reminder: json['reminder'] as String,
      sourceModel: settings.model,
    );
  }

  Future<List<AiModelOption>> listModels() async {
    final response = await _getJson(_endpoint('/models'));
    final data = response['data'] as List<dynamic>? ?? const [];
    return data
        .map((item) {
          final map = item as Map<String, dynamic>;
          final id = map['id'] as String? ?? '';
          final ownedBy = map['owned_by'] as String?;
          return AiModelOption(
            id: id,
            label: ownedBy?.isNotEmpty == true ? '$id · $ownedBy' : id,
          );
        })
        .where((item) => item.id.isNotEmpty)
        .toList();
  }

  Future<MbtiExtractionResult> extractMbtiFromImage({
    required List<int> imageBytes,
    required String mimeType,
  }) async {
    if (imageBytes.isEmpty) {
      throw StateError('没有读到图片内容，换一张截图再试试。');
    }

    final payload = {
      'model': settings.model,
      'reasoning': {'effort': 'low'},
      'input': [
        {
          'role': 'system',
          'content': [
            {
              'type': 'input_text',
              'text':
                  '你是 MBTI 结果提取助手。'
                  '任务：从截图中尽可能提取 MBTI 类型和四个维度百分比。'
                  '如果截图没有明确百分比，可根据截图上下文做保守估计，并把不确定性写进 note。'
                  '只输出 JSON，不要输出额外解释。',
            },
          ],
        },
        {
          'role': 'user',
          'content': [
            {'type': 'input_text', 'text': '请从这张 MBTI 结果图提取结构化结果。'},
            {
              'type': 'input_image',
              'image_url': 'data:$mimeType;base64,${base64Encode(imageBytes)}',
            },
          ],
        },
      ],
      'text': {
        'format': {
          'type': 'json_schema',
          'name': 'mbti_extraction',
          'strict': true,
          'schema': {
            'type': 'object',
            'properties': {
              'mbti_type': {'type': 'string'},
              'e_percent': {'type': 'integer'},
              'n_percent': {'type': 'integer'},
              't_percent': {'type': 'integer'},
              'j_percent': {'type': 'integer'},
              'confidence': {'type': 'integer'},
              'note': {'type': 'string'},
            },
            'required': [
              'mbti_type',
              'e_percent',
              'n_percent',
              't_percent',
              'j_percent',
              'confidence',
              'note',
            ],
            'additionalProperties': false,
          },
        },
      },
    };

    final responseBody = await _postJson(_endpoint('/responses'), payload);
    final text = _extractOutputText(responseBody);
    final json = jsonDecode(text) as Map<String, dynamic>;

    int clampPercent(dynamic value) {
      return ((value as num?)?.toInt() ?? 50).clamp(0, 100);
    }

    final type = (json['mbti_type'] as String? ?? '').trim().toUpperCase();
    if (type.length < 4) {
      throw StateError('图片提取到的 MBTI 类型不完整，请手动补全后保存。');
    }

    return MbtiExtractionResult(
      mbtiType: type.substring(0, 4),
      ePercent: clampPercent(json['e_percent']),
      nPercent: clampPercent(json['n_percent']),
      tPercent: clampPercent(json['t_percent']),
      jPercent: clampPercent(json['j_percent']),
      confidence: clampPercent(json['confidence']),
      note: (json['note'] as String? ?? '').trim(),
    );
  }

  Uri _endpoint(String path) {
    final base = settings.baseUrl.trim().endsWith('/')
        ? settings.baseUrl.trim().substring(
            0,
            settings.baseUrl.trim().length - 1,
          )
        : settings.baseUrl.trim();
    return Uri.parse('$base$path');
  }

  String _buildUserPrompt({
    required UserProfile profile,
    required Relationship relationship,
    required List<DiaryEntry> diaries,
    required List<MoodEntry> moods,
    required List<WhisperEntry> whispers,
    required List<MusicShare> musicShares,
    required List<CalendarEvent> events,
    required List<String> testSnapshots,
  }) {
    final diaryLines = diaries
        .take(6)
        .map(
          (item) => '- ${item.createdAt.toIso8601String()} | ${item.content}',
        )
        .join('\n');
    final moodLines = moods
        .take(6)
        .map(
          (item) =>
              '- ${item.createdAt.toIso8601String()} | ${item.moodKey} | ${item.note ?? ''}',
        )
        .join('\n');
    final whisperLines = whispers
        .take(5)
        .map(
          (item) => '- ${item.createdAt.toIso8601String()} | ${item.content}',
        )
        .join('\n');
    final musicLines = musicShares
        .take(5)
        .map(
          (item) =>
              '- ${item.createdAt.toIso8601String()} | ${item.songTitle} | ${item.note ?? ''}',
        )
        .join('\n');
    final eventLines = events
        .take(4)
        .map((item) => '- ${item.eventDate.toIso8601String()} | ${item.title}')
        .join('\n');

    return '''
当前用户昵称：${profile.nickname}
所在城市：${profile.city ?? '未填写'}
关系天数：${relationship.relationshipDays}
关系成员数：${relationship.members.length}

最近日记：
${diaryLines.isEmpty ? '- 暂无' : diaryLines}

最近心情：
${moodLines.isEmpty ? '- 暂无' : moodLines}

最近悄悄话：
${whisperLines.isEmpty ? '- 暂无' : whisperLines}

最近音乐分享：
${musicLines.isEmpty ? '- 暂无' : musicLines}

最近日历事件：
${eventLines.isEmpty ? '- 暂无' : eventLines}

最近测试结果：
${testSnapshots.isEmpty ? '- 暂无' : testSnapshots.join('\n')}

输出要求：
1. relationship_portrait 用一句可爱的中文，像“你们是慢热稳定型，靠日常陪伴悄悄升温”。
2. summary 控制在 30 字内，适合放首页。
3. sweet_moments 给 2 条以内，必须基于已有记录。
4. talk_prompt 给 1 条温柔、可执行的话题建议。
5. compatibility_analysis 要点出你们在哪些维度贴合、哪里容易错位。
6. compatibility_suggestions 给 2 条以内，具体一点。
''';
  }

  Future<Map<String, dynamic>> _postJson(
    Uri uri,
    Map<String, dynamic> payload,
  ) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 12);

    try {
      final request = await client.postUrl(uri);
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${settings.apiKey}',
      );
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.add(utf8.encode(jsonEncode(payload)));

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('AI 网关请求失败：${response.statusCode} $body', uri: uri);
      }
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 12);

    try {
      final request = await client.getUrl(uri);
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${settings.apiKey}',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('模型列表请求失败：${response.statusCode} $body', uri: uri);
      }
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  String _extractOutputText(Map<String, dynamic> body) {
    final direct = body['output_text'];
    if (direct is String && direct.trim().isNotEmpty) {
      return direct.trim();
    }

    final output = body['output'] as List?;
    if (output != null) {
      for (final item in output) {
        final content = (item as Map<String, dynamic>)['content'] as List?;
        if (content == null) continue;
        for (final chunk in content) {
          final map = chunk as Map<String, dynamic>;
          final text = map['text'];
          if (text is String && text.trim().isNotEmpty) {
            return text.trim();
          }
        }
      }
    }

    throw StateError('AI 返回里没有可解析的文本结果。');
  }
}
