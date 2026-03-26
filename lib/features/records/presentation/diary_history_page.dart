import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_card.dart';
import '../../../shared/enums/record_visibility.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/providers/app_providers.dart';

class DiaryHistoryPage extends ConsumerStatefulWidget {
  const DiaryHistoryPage({super.key});

  @override
  ConsumerState<DiaryHistoryPage> createState() => _DiaryHistoryPageState();
}

class _DiaryHistoryPageState extends ConsumerState<DiaryHistoryPage> {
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
                    '搜索日记',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: keywordController,
                    decoration: InputDecoration(
                      hintText: '输入关键词（内容/发布人）',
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
    final diaryAsync = ref.watch(diaryEntriesProvider);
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
        child: diaryAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFFB13B6A)),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: StateCard(
              title: '日记加载失败',
              message: e.toString(),
              icon: Icons.error_outline,
            ),
          ),
          data: (entries) {
            final visibleEntries =
                entries
                    .where(
                      (entry) =>
                          entry.authorProfileId == currentUserId ||
                          entry.visibility == RecordVisibility.couple,
                    )
                    .toList()
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            final keywordLower = _keyword.trim().toLowerCase();
            final filteredEntries = visibleEntries.where((entry) {
              final author = (memberNameMap[entry.authorProfileId] ?? '')
                  .toLowerCase();
              final content = entry.content.toLowerCase();
              final keywordMatched =
                  keywordLower.isEmpty ||
                  content.contains(keywordLower) ||
                  author.contains(keywordLower);
              final dateMatched =
                  _selectedDate == null ||
                  _isSameDay(entry.createdAt, _selectedDate!);
              return keywordMatched && dateMatched;
            }).toList();

            if (visibleEntries.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: StateCard(
                  title: '还没有可查看的日记',
                  message: '你发布后的公开日记和自己的日记会显示在这里。',
                  icon: Icons.menu_book_outlined,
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
                              icon: const Icon(Icons.close_rounded),
                              color: const Color(0xFF8E8188),
                              tooltip: '返回',
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
                      sliver: SliverList.list(
                        children: [
                          Row(
                            children: [
                              Text(
                                '日记本',
                                style: Theme.of(context).textTheme.displaySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF3A3136),
                                    ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDE5EF),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _hasFilters
                                      ? '筛选结果 (${filteredEntries.length})'
                                      : '全部记录 (${visibleEntries.length})',
                                  style: const TextStyle(
                                    color: Color(0xFFB13B6A),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '珍藏我们在一起的每一个瞬间',
                            style: TextStyle(color: Color(0xFF8C8087)),
                          ),
                          const SizedBox(height: 18),
                          if (filteredEntries.isEmpty)
                            const StateCard(
                              title: '没有匹配到日记',
                              message: '换个关键词或日期试试吧。',
                              icon: Icons.search_off_rounded,
                            )
                          else
                            ..._buildTimelineEntries(
                              context: context,
                              entries: filteredEntries,
                              currentUserId: currentUserId,
                              memberNameMap: memberNameMap,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 20,
                  bottom: 28,
                  child: FloatingActionButton(
                    heroTag: 'diary-history-fab',
                    onPressed: () => context.push('/records/diary/new'),
                    backgroundColor: const Color(0xFFB13B6A),
                    child: const Icon(Icons.edit_rounded, color: Colors.white),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildTimelineEntries({
    required BuildContext context,
    required List<DiaryEntry> entries,
    required String? currentUserId,
    required Map<String, String> memberNameMap,
  }) {
    final widgets = <Widget>[];
    DateTime? currentDay;

    for (final entry in entries) {
      final day = DateTime(
        entry.createdAt.year,
        entry.createdAt.month,
        entry.createdAt.day,
      );
      final changedDay = currentDay == null || currentDay != day;
      if (changedDay) {
        currentDay = day;
        widgets.add(const SizedBox(height: 10));
        widgets.add(_DateDivider(label: _dayLabel(day)));
        widgets.add(const SizedBox(height: 10));
      }

      final isMe = entry.authorProfileId == currentUserId;
      widgets.add(
        _DiaryBubble(
          entry: entry,
          isMe: isMe,
          authorName: memberNameMap[entry.authorProfileId] ?? '未知',
          onTap: () => context.push('/records/diary/${entry.id}'),
        ),
      );
      widgets.add(const SizedBox(height: 14));
    }

    return widgets;
  }

  String _dayLabel(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == today) return 'TODAY';
    if (day == yesterday) return 'YESTERDAY';
    return DateFormat('dd MMM').format(day).toUpperCase();
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0x30A89DA4), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFFAAA0A8),
              letterSpacing: 1.3,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const Expanded(child: Divider(color: Color(0x30A89DA4), thickness: 1)),
      ],
    );
  }
}

class _DiaryBubble extends StatelessWidget {
  const _DiaryBubble({
    required this.entry,
    required this.isMe,
    required this.authorName,
    required this.onTap,
  });

  final DiaryEntry entry;
  final bool isMe;
  final String authorName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isMe
        ? const Color(0xFFFCE4EC)
        : const Color(0xFFE3F2FD);
    final weatherText = _fakeWeather(entry.createdAt);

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
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                authorName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF3A3136),
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.wb_sunny_rounded,
                              size: 14,
                              color: Color(0xFF9A6A1E),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              weatherText,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF9A6A1E),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (entry.imageUrl?.isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.network(
                              entry.imageUrl!,
                              height: 140,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 140,
                                color: const Color(0x33FFFFFF),
                                alignment: Alignment.center,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          entry.content,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: Color(0xFF4F454C),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            DateFormat('HH:mm').format(entry.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF90868D),
                              fontWeight: FontWeight.w600,
                            ),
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

  String _fakeWeather(DateTime dateTime) {
    final temp = 16 + (dateTime.day % 10);
    return '$temp°C';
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
