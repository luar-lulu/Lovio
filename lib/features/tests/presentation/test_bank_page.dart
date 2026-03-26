import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../domain/relationship_test_models.dart';
import 'test_bank_controller.dart';

class TestBankPage extends ConsumerWidget {
  const TestBankPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(relationshipTestCatalogProvider);
    final completedAsync = ref.watch(completedRelationshipTestsProvider);
    final customAsync = ref.watch(customRelationshipTestCatalogProvider);
    final heroDefinition = catalog.firstWhere(
      (item) => item.id == 'xp_official',
      orElse: () => catalog.first,
    );

    return SweetScaffold(
      title: '测试题库',
      showHeader: false,
      body: completedAsync.when(
        data: (completed) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TopBar(onBack: () => context.pop()),
            const SizedBox(height: 14),
            _HeroCard(
              definition: heroDefinition,
              onTap: () => _openDefinition(context, heroDefinition),
            ),
            const SizedBox(height: 16),
            _LevelCard(),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  '分类题库',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: customAsync.isLoading
                      ? null
                      : () => _showCreateBankSheet(context, ref),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFE7F0),
                    foregroundColor: const Color(0xFFA33761),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('新增题库'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: catalog.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              itemBuilder: (context, index) {
                final definition = catalog[index];
                final completedCount = completed
                    .where((item) => item.testId == definition.id)
                    .length;
                return _BankGridCard(
                  definition: definition,
                  index: index,
                  completedCount: completedCount,
                  onTap: () => _openDefinition(context, definition),
                );
              },
            ),
          ],
        ),
        error: (error, _) => StateCard(
          title: '测试题库加载失败',
          message: error.toString(),
          icon: Icons.error_outline,
        ),
        loading: () => const StateCard(
          title: '正在翻出题库',
          message: '马上就把这些小测试摆好给你看。',
          icon: Icons.hourglass_top_rounded,
        ),
      ),
    );
  }

  Future<void> _openDefinition(
    BuildContext context,
    RelationshipTestDefinition definition,
  ) async {
    final hasExternal = definition.externalUrl?.trim().isNotEmpty == true;
    if (hasExternal) {
      final uri = Uri.parse(definition.externalUrl!);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('打开官网失败，请稍后再试。')));
      }
      return;
    }
    if (context.mounted) {
      context.push('/home/tests/${definition.id}');
    }
  }

  Future<void> _showCreateBankSheet(BuildContext context, WidgetRef ref) async {
    final titleController = TextEditingController();
    final subtitleController = TextEditingController();
    final descriptionController = TextEditingController();
    final dimensionsController = TextEditingController(
      text: '沟通感受, 安全感, 仪式感, 新鲜感',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 12,
            top: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8FB),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '新增题库',
                  style: Theme.of(
                    ctx,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: '题库名称',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subtitleController,
                  decoration: const InputDecoration(
                    labelText: '副标题（可选）',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '说明（可选）',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dimensionsController,
                  decoration: const InputDecoration(
                    labelText: '维度（逗号分隔）',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final title = titleController.text.trim();
                      if (title.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('先填一个题库名称哦。')),
                        );
                        return;
                      }
                      final dimensions = dimensionsController.text
                          .split(',')
                          .map((item) => item.trim())
                          .where((item) => item.isNotEmpty)
                          .toList();
                      await ref
                          .read(customRelationshipTestCatalogProvider.notifier)
                          .addCustomBank(
                            title: title,
                            subtitle: subtitleController.text,
                            description: descriptionController.text,
                            dimensions: dimensions,
                          );
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('新题库已添加。')),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFA33761),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('创建题库'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFFA33761),
              ),
            ),
          ),
          Text(
            '测试题库',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: const Color(0xFFA33761),
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.definition, required this.onTap});

  final RelationshipTestDefinition definition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFA33761), Color(0xFFEE739D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332E1F28),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            top: -8,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 72,
              color: Colors.white.withValues(alpha: 0.17),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '每周必测',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '默契挑战',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                definition.subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFA33761),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 11,
                  ),
                ),
                child: const Text(
                  '开始测试',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFFFEFD5),
                ),
                child: const Icon(
                  Icons.stars_rounded,
                  color: Color(0xFF8A650E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '当前等级',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF7C7178),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '灵魂伴侣',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '850 / 1000 EXP',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: const Color(0xFFA33761),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: const LinearProgressIndicator(
              minHeight: 10,
              value: 0.85,
              backgroundColor: Color(0xFFE7E1E5),
              valueColor: AlwaysStoppedAnimation(Color(0xFFA33761)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              _Badge(
                icon: Icons.favorite_rounded,
                label: '百日纪念',
                color: Color(0xFFEF6A8E),
              ),
              _Badge(
                icon: Icons.cloud_rounded,
                label: '异地无阻',
                color: Color(0xFF5C8EE6),
              ),
              _Badge(
                icon: Icons.wb_sunny_rounded,
                label: '默契达人',
                color: Color(0xFFD4A22A),
              ),
              _Badge(
                icon: Icons.lock_rounded,
                label: '未来共筑',
                color: Color(0xFFA8A3A8),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.12),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: const Color(0xFF7B7178),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BankGridCard extends StatelessWidget {
  const _BankGridCard({
    required this.definition,
    required this.index,
    required this.completedCount,
    required this.onTap,
  });

  final RelationshipTestDefinition definition;
  final int index;
  final int completedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = _palette(index);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFCF8FB),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF0E8EE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.withValues(alpha: 0.13),
              ),
              child: Icon(_icon(definition.id, index), color: palette),
            ),
            const Spacer(),
            Text(
              definition.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              '${definition.questions.length} 题可用${completedCount > 0 ? ' · 已完成 $completedCount' : ''}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: const Color(0xFF81757D)),
            ),
          ],
        ),
      ),
    );
  }

  Color _palette(int index) {
    const colors = [
      Color(0xFFEC5E9E),
      Color(0xFFB58A2B),
      Color(0xFF2E7D88),
      Color(0xFF4C74D9),
    ];
    return colors[index % colors.length];
  }

  IconData _icon(String id, int index) {
    if (id.contains('mbti')) return Icons.psychology_rounded;
    if (id.contains('xp')) return Icons.auto_awesome_rounded;
    const icons = [
      Icons.favorite_rounded,
      Icons.balance_rounded,
      Icons.map_rounded,
      Icons.psychology_alt_rounded,
    ];
    return icons[index % icons.length];
  }
}
