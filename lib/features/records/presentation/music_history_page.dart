import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/state_card.dart';
import '../../../shared/models/music_share.dart';
import '../../../shared/providers/app_providers.dart';

class MusicHistoryPage extends ConsumerStatefulWidget {
  const MusicHistoryPage({super.key});

  @override
  ConsumerState<MusicHistoryPage> createState() => _MusicHistoryPageState();
}

class _MusicHistoryPageState extends ConsumerState<MusicHistoryPage> {
  String _keyword = '';
  DateTime? _selectedDate;

  bool get _hasFilters => _keyword.trim().isNotEmpty || _selectedDate != null;

  Future<void> _openSearchSheet(BuildContext context) async {
    final keywordController = TextEditingController(text: _keyword);
    DateTime? tempDate = _selectedDate;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFAFC),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                14,
                16,
                14 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '搜索音乐记录',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: keywordController,
                    decoration: InputDecoration(
                      hintText: '输入关键词（歌名/文案/发布人）',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: const Color(0xFFF6EEF3),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: tempDate ?? DateTime.now(),
                              firstDate: DateTime(2020, 1, 1),
                              lastDate: DateTime(2100, 12, 31),
                            );
                            if (picked != null) {
                              setSheetState(() => tempDate = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_month_rounded),
                          label: Text(
                            tempDate == null
                                ? '按日期筛选'
                                : DateFormat('yyyy-MM-dd').format(tempDate!),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => setSheetState(() => tempDate = null),
                        child: const Text('清空日期'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          keywordController.clear();
                          setState(() {
                            _keyword = '';
                            _selectedDate = null;
                          });
                          Navigator.of(sheetContext).pop();
                        },
                        child: const Text('重置'),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () {
                          setState(() {
                            _keyword = keywordController.text.trim();
                            _selectedDate = tempDate;
                          });
                          Navigator.of(sheetContext).pop();
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('应用筛选'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final musicAsync = ref.watch(musicSharesProvider);
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final relationship = ref.watch(currentRelationshipProvider).valueOrNull;
    final currentUserId = profile?.id;
    final memberNameMap = <String, String>{
      if (profile != null) profile.id: profile.nickname,
      for (final member in (relationship?.members ?? const []))
        member.userProfileId: member.nickname,
    };

    return Scaffold(
      backgroundColor: const Color(0xFFFEF8FA),
      body: SafeArea(
        child: musicAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFFB13B6A)),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: StateCard(
              title: '音乐历史加载失败',
              message: e.toString(),
              icon: Icons.error_outline,
            ),
          ),
          data: (items) {
            final sorted = [...items]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            final keywordLower = _keyword.trim().toLowerCase();
            final filtered = sorted.where((item) {
              final author = (memberNameMap[item.authorProfileId] ?? '')
                  .toLowerCase();
              final song = item.songTitle.toLowerCase();
              final note = (item.note ?? '').toLowerCase();
              final source = item.sourceUrl.toLowerCase();
              final keywordMatched =
                  keywordLower.isEmpty ||
                  song.contains(keywordLower) ||
                  note.contains(keywordLower) ||
                  source.contains(keywordLower) ||
                  author.contains(keywordLower);
              final dateMatched =
                  _selectedDate == null ||
                  _isSameDay(item.createdAt, _selectedDate!);
              return keywordMatched && dateMatched;
            }).toList();
            if (sorted.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: StateCard(
                  title: '还没有音乐记录',
                  message: '分享第一首歌后，这里就会出现啦。',
                  icon: Icons.music_note_outlined,
                ),
              );
            }

            return Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Container(
                        color: const Color(0xFFF3ECEF),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: Color(0xFFB13B6A),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'SweetheartHaven',
                              style: TextStyle(
                                color: Color(0xFFB13B6A),
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => _openSearchSheet(context),
                              icon: const Icon(Icons.search_rounded),
                              color: const Color(0xFF3A3136),
                              tooltip: '搜索',
                            ),
                            IconButton(
                              onPressed: () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go('/records');
                                }
                              },
                              tooltip: '关闭',
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Color(0xFF8E7C87),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
                      sliver: SliverList.list(
                        children: [
                          const _MusicHero(),
                          const SizedBox(height: 16),
                          const _MusicCountCard(),
                          const SizedBox(height: 18),
                          Row(
                            children: const [
                              Icon(
                                Icons.circle,
                                size: 8,
                                color: Color(0xFFB13B6A),
                              ),
                              SizedBox(width: 8),
                              Text(
                                '最近分享',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF3A3136),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_hasFilters)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                '筛选结果 (${filtered.length})',
                                style: const TextStyle(
                                  color: Color(0xFFB13B6A),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (filtered.isEmpty)
                            const StateCard(
                              title: '没有匹配到音乐记录',
                              message: '换个关键词或日期再试试～',
                              icon: Icons.search_off_rounded,
                            )
                          else
                            for (int i = 0; i < filtered.length; i++) ...[
                              _MusicBubble(
                                item: filtered[i],
                                authorName:
                                    memberNameMap[filtered[i]
                                        .authorProfileId] ??
                                    '未知用户',
                                isMe:
                                    filtered[i].authorProfileId ==
                                    currentUserId,
                              ),
                              if (i == 1) ...[
                                const SizedBox(height: 14),
                                const _MusicVisualCard(),
                              ],
                              const SizedBox(height: 12),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 20,
                  bottom: 28,
                  child: FloatingActionButton(
                    heroTag: 'music-history-share-fab',
                    onPressed: () => context.push('/records/music/new'),
                    backgroundColor: const Color(0xFFB13B6A),
                    child: const Icon(Icons.share_rounded, color: Colors.white),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _MusicHero extends StatelessWidget {
  const _MusicHero();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Expanded(
              child: Text(
                '音乐记录',
                style: TextStyle(
                  fontSize: 38,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFB13B6A),
                ),
              ),
            ),
            Icon(Icons.auto_awesome_rounded, color: Color(0xFFEABFD1)),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Shared melodies from our hearts',
          style: TextStyle(color: Color(0xFF8B7F86)),
        ),
      ],
    );
  }
}

class _MusicCountCard extends StatelessWidget {
  const _MusicCountCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF6EEDF),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: const [
          Text(
            '128',
            style: TextStyle(
              fontSize: 40,
              height: 1,
              fontWeight: FontWeight.w900,
              color: Color(0xFF8E6723),
            ),
          ),
          SizedBox(height: 4),
          Text(
            '全部音乐',
            style: TextStyle(
              color: Color(0xFF8E6723),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8),
          Divider(height: 1, color: Color(0x30A18A5A)),
          SizedBox(height: 8),
          Text(
            'Since 2022.05.20',
            style: TextStyle(
              color: Color(0xFF9A8A6A),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MusicVisualCard extends StatelessWidget {
  const _MusicVisualCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFF7ECEF), Color(0xFFF2E7EA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              'https://images.unsplash.com/photo-1511379938547-c1f69419868d?auto=format&fit=crop&w=800&q=80',
              width: 150,
              height: 150,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '我们的浪漫时刻',
            style: TextStyle(
              color: Color(0xFFB13B6A),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            '每个音符都藏着想对你说的话',
            style: TextStyle(color: Color(0xFF8D8188), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _MusicBubble extends StatelessWidget {
  const _MusicBubble({
    required this.item,
    required this.authorName,
    required this.isMe,
  });

  final MusicShare item;
  final String authorName;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isMe
        ? const Color(0xFFFCE4EC)
        : const Color(0xFFE0F7FA);
    final accentColor = isMe
        ? const Color(0xFFB13B6A)
        : const Color(0xFF267C86);
    return Row(
      mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 330),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: isMe ? null : -7,
                right: isMe ? -7 : null,
                top: 14,
                child: CustomPaint(
                  size: const Size(8, 16),
                  painter: _BubbleTailPainter(
                    color: bubbleColor,
                    isRight: isMe,
                  ),
                ),
              ),
              Material(
                color: bubbleColor,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _openSource(item.sourceUrl),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isMe
                                ? Icons.music_note_rounded
                                : Icons.album_rounded,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.songTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF3A3136),
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.open_in_new_rounded,
                                    size: 14,
                                    color: Color(0xFF8C8087),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$authorName · ${DateFormat('yyyy.MM.dd · HH:mm').format(item.createdAt)}',
                                style: TextStyle(
                                  color: accentColor.withValues(alpha: 0.68),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                              if (item.note?.isNotEmpty == true) ...[
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.42),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    item.note!,
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                      fontSize: 12,
                                      color: Color(0xFF4F454C),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openSource(String sourceUrl) async {
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _BubbleTailPainter extends CustomPainter {
  const _BubbleTailPainter({required this.color, required this.isRight});

  final Color color;
  final bool isRight;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (isRight) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, size.height / 2)
        ..lineTo(0, size.height)
        ..close();
    } else {
      path
        ..moveTo(size.width, 0)
        ..lineTo(0, size.height / 2)
        ..lineTo(size.width, size.height)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _BubbleTailPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.isRight != isRight;
  }
}
