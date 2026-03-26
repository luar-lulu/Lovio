import 'dart:math';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/models/relationship_member.dart';
import '../../../shared/providers/app_providers.dart';

class CoupleGamesPage extends ConsumerStatefulWidget {
  const CoupleGamesPage({super.key});

  @override
  ConsumerState<CoupleGamesPage> createState() => _CoupleGamesPageState();
}

class _CoupleGamesPageState extends ConsumerState<CoupleGamesPage> {
  static const _pickOptions = [
    '今晚去吃火锅',
    '下班后散步买奶茶',
    '周末一起看一部老电影',
    '找一家新餐厅试试看',
    '一起做顿简单晚饭',
    '去便利店买零食然后压马路',
  ];

  static const _quizPrompts = [
    '如果突然有一天假期，ta 最想怎么放松？',
    'ta 最近最需要被安慰的瞬间是什么？',
    '你们约会时，ta 最在意的细节是什么？',
    '如果今晚只能选一个安排，ta 更想聊天还是出门？',
  ];

  static const _truthPrompts = [
    '最近一次你偷偷被 ta 打动，是哪一个小瞬间？',
    '你最想和 ta 一起补上的一个约会是什么？',
    '最近哪句话其实你很想听 ta 主动说？',
    '你觉得你们现在最像哪一种情侣组合？为什么？',
  ];

  static const _praisePrompts = [
    '夸夸 ta 今天最让你心动的一件小事',
    '说一句你最喜欢 ta 的相处细节',
    '夸 ta 最近做得特别好的一个决定',
    '夸 ta 一句你平时害羞没说出口的话',
  ];

  static const _tagSuggestions = [
    '会接住情绪的小太阳',
    '约会行程小导演',
    '深夜认真倾听官',
    '贴贴补给站',
    '超会给安全感',
  ];

  final _random = Random();
  String _pickedPlan = _pickOptions.first;
  String _quizPrompt = _quizPrompts.first;
  String _truthPrompt = _truthPrompts.first;
  String _praisePrompt = _praisePrompts.first;
  final _customTagController = TextEditingController();
  final List<String> _customTruthPrompts = [];
  final List<String> _tagHistory = [];
  Uint8List? _challengeCoverBytes;

  @override
  void dispose() {
    _customTagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final relationship = ref.watch(currentRelationshipProvider).valueOrNull;
    final myProfileId = profile?.id;
    RelationshipMember? meMember;
    RelationshipMember? partnerMember;
    for (final member
        in relationship?.members ?? const <RelationshipMember>[]) {
      if (myProfileId != null && member.userProfileId == myProfileId) {
        meMember = member;
      } else if (partnerMember == null) {
        partnerMember = member;
      }
    }
    final leftAvatar = meMember?.avatarUrl ?? profile?.avatarUrl;
    final rightAvatar = partnerMember?.avatarUrl;
    final dayCount = relationship?.relationshipDays ?? 0;

    return SweetScaffold(
      title: '情侣游戏',
      showHeader: false,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _Avatar(url: leftAvatar),
              const SizedBox(width: 10),
              Text(
                'Sweetheart Haven',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: const Color(0xFFA33761),
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close_rounded, color: Color(0xFFA33761)),
                tooltip: '关闭',
              ),
              _Avatar(url: rightAvatar),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '今天玩点什么呢',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '今天想玩点什么？✨',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF7E727A),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFDCE8),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$dayCount 天',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFFA33761),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final useTwoColumns = constraints.maxWidth > 760;
              final cards = [
                _GameCard(
                  icon: Icons.restaurant_rounded,
                  iconBg: const Color(0xFFFFE0AE),
                  title: '今天吃什么？',
                  description: '纠结终结者！让转盘替你们决定今晚的大餐。',
                  buttonText: '去转转看',
                  onPressed: () {
                    setState(() {
                      _pickedPlan =
                          _pickOptions[_random.nextInt(_pickOptions.length)];
                    });
                    _showResultDialog(
                      context,
                      title: '今晚安排',
                      content: _pickedPlan,
                    );
                  },
                  trailingIcon: Icons.arrow_forward_ios_rounded,
                ),
                _GameCard(
                  icon: Icons.quiz_rounded,
                  iconBg: const Color(0xFFCBEFF4),
                  title: '默契大考验',
                  description: '是非判断题，看看你们到底有多了解对方？',
                  buttonText: '开始挑战',
                  onPressed: () {
                    final truthPool = [
                      ..._truthPrompts,
                      ..._customTruthPrompts,
                    ];
                    setState(() {
                      _quizPrompt =
                          _quizPrompts[_random.nextInt(_quizPrompts.length)];
                      _truthPrompt =
                          truthPool[_random.nextInt(truthPool.length)];
                    });
                    _showQuizDialog(context);
                  },
                  trailingIcon: Icons.bolt_rounded,
                ),
              ];
              if (useTwoColumns) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 14),
                    Expanded(child: cards[1]),
                  ],
                );
              }
              return Column(
                children: [cards[0], const SizedBox(height: 14), cards[1]],
              );
            },
          ),
          const SizedBox(height: 16),
          _ComplimentCard(
            prompt: _praisePrompt,
            onPraise: () {
              setState(() {
                _praisePrompt =
                    _praisePrompts[_random.nextInt(_praisePrompts.length)];
              });
              _showResultDialog(context, title: '今日夸夸', content: _praisePrompt);
            },
            onOpenHistory: () => _showTagPanel(context),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '最近挑战',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: const Color(0xFF8A650E),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          if (_challengeCoverBytes != null)
                            Image.memory(
                              _challengeCoverBytes!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            )
                          else
                            Image.network(
                              'https://images.unsplash.com/photo-1522673607200-164d1b6ce486?q=80&w=300&auto=format&fit=crop',
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 56,
                                height: 56,
                                color: const Color(0xFFFFE3B2),
                                child: const Icon(Icons.favorite_rounded),
                              ),
                            ),
                          Positioned.fill(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _pickChallengeCover,
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '默契大考验',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '达成度：98%（极度契合）',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xFF7E727A)),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFFE0AE),
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Color(0xFF8A650E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showResultDialog(
    BuildContext context, {
    required String title,
    required String content,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('知道啦'),
          ),
        ],
      ),
    );
  }

  Future<void> _showQuizDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('默契挑战'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('题目：$_quizPrompt'),
            const SizedBox(height: 12),
            Text('真心话：$_truthPrompt'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('开始回答'),
          ),
        ],
      ),
    );
  }

  Future<void> _showTagPanel(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '贴标签实验室',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _tagSuggestions
                      .map(
                        (tag) => ActionChip(
                          label: Text(tag),
                          onPressed: () {
                            setState(() => _tagHistory.insert(0, tag));
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _customTagController,
                  decoration: const InputDecoration(
                    labelText: '自定义标签',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () {
                      final value = _customTagController.text.trim();
                      if (value.isEmpty) return;
                      setState(() {
                        _tagHistory.insert(0, value);
                        _customTagController.clear();
                      });
                    },
                    child: const Text('保存标签'),
                  ),
                ),
                if (_tagHistory.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '最近贴过',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _tagHistory
                        .take(8)
                        .map(
                          (tag) => Chip(
                            label: Text(tag),
                            onDeleted: () {
                              setState(() {
                                _tagHistory.remove(tag);
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickChallengeCover() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'images',
            extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
          ),
        ],
        confirmButtonText: '选择图片',
      );
      if (!mounted || file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) return;
      setState(() => _challengeCoverBytes = bytes);
    } catch (_) {}
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final raw = url?.trim() ?? '';
    final isNetwork = raw.startsWith('http://') || raw.startsWith('https://');
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFE7DDE3),
      ),
      child: ClipOval(
        child: isNetwork
            ? Image.network(
                raw,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded),
              )
            : Center(
                child: Text(
                  raw.isNotEmpty ? String.fromCharCode(raw.runes.first) : '🙂',
                  style: const TextStyle(fontSize: 17),
                ),
              ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onPressed,
    required this.trailingIcon,
  });

  final IconData icon;
  final Color iconBg;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onPressed;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 26, color: const Color(0xFF3C363A)),
              ),
              const Spacer(),
              const Icon(Icons.favorite_rounded, color: Color(0xFFD8B5C6)),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF7E727A)),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB13B6A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: onPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(buttonText),
                  const SizedBox(width: 6),
                  Icon(trailingIcon, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplimentCard extends StatelessWidget {
  const _ComplimentCard({
    required this.prompt,
    required this.onPraise,
    required this.onOpenHistory,
  });

  final String prompt;
  final VoidCallback onPraise;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F0F4),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFDCE8),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '❤ 每日夸夸',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: const Color(0xFFB13B6A),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '互夸实验室',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            '把你的爱意化成具体的赞美，每天给对方一点点小惊喜。',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF7E727A)),
          ),
          const SizedBox(height: 12),
          Text(
            '示例：$prompt',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF6E5560),
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPraise,
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('夸夸 TA'),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 54,
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    backgroundColor: const Color(0xFFFF6FA8),
                  ),
                  onPressed: onOpenHistory,
                  child: const Icon(Icons.history_edu_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
