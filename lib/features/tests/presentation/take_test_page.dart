import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/providers/app_providers.dart';
import '../domain/relationship_test_models.dart';
import 'test_bank_controller.dart';

class TakeTestPage extends ConsumerStatefulWidget {
  const TakeTestPage({super.key, required this.testId});

  final String testId;

  @override
  ConsumerState<TakeTestPage> createState() => _TakeTestPageState();
}

class _TakeTestPageState extends ConsumerState<TakeTestPage> {
  String? _respondentProfileId;
  String? _respondentNickname;
  final Map<int, RelationshipTestOption> _answers = {};

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(relationshipTestCatalogProvider);
    final actionState = ref.watch(completedRelationshipTestsProvider);
    final relationship = ref.watch(currentRelationshipProvider).valueOrNull;
    final definition = catalog
        .where((item) => item.id == widget.testId)
        .firstOrNull;

    ref.listen<AsyncValue<List<CompletedRelationshipTest>>>(
      completedRelationshipTestsProvider,
      (previous, next) {
        if (previous?.isLoading != true) return;
        next.whenOrNull(
          data: (_) {
            if (mounted) Navigator.of(context).pop();
          },
          error: (error, _) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error.toString())));
          },
        );
      },
    );

    if (definition == null) {
      return const SweetScaffold(
        title: '测试不存在',
        body: StateCard(
          title: '这份测试好像不见啦',
          message: '可能还没开放，或者你点进了一个旧链接。',
          icon: Icons.quiz_outlined,
        ),
      );
    }

    if (definition.externalUrl?.trim().isNotEmpty == true) {
      return SweetScaffold(
        title: definition.title,
        body: SweetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                definition.subtitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(definition.description),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () =>
                      _openExternalTest(context, definition.externalUrl!),
                  child: const Text('打开 16Personalities 官方测试'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SweetScaffold(
      title: definition.title,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  definition.subtitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(definition.description),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _respondentProfileId,
                  decoration: const InputDecoration(
                    labelText: '这份测试是谁做的',
                    border: OutlineInputBorder(),
                  ),
                  items: (relationship?.members ?? const [])
                      .map(
                        (member) => DropdownMenuItem(
                          value: member.userProfileId,
                          child: Text(member.nickname),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null || relationship == null) return;
                    final member = relationship.members.firstWhere(
                      (item) => item.userProfileId == value,
                    );
                    setState(() {
                      _respondentProfileId = value;
                      _respondentNickname = member.nickname;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (var index = 0; index < definition.questions.length; index++) ...[
            _QuestionCard(
              index: index + 1,
              question: definition.questions[index],
              selected: _answers[index],
              onChanged: (option) {
                setState(() {
                  _answers[index] = option;
                });
              },
            ),
            if (index < definition.questions.length - 1)
              const SizedBox(height: 16),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: actionState.isLoading
                  ? null
                  : () => _submit(definition),
              child: Text(actionState.isLoading ? '提交中...' : '提交这份测试'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit(RelationshipTestDefinition definition) async {
    if (_respondentProfileId == null || _respondentNickname == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('先选一下这份测试是谁做的哦。')));
      return;
    }
    if (_answers.length != definition.questions.length) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('还有题没做完呢，先把它们填完吧。')));
      return;
    }

    await ref
        .read(completedRelationshipTestsProvider.notifier)
        .submitResult(
          definition: definition,
          respondentProfileId: _respondentProfileId!,
          respondentNickname: _respondentNickname!,
          answers: List.generate(
            definition.questions.length,
            (index) => _answers[index]!,
          ),
        );
  }

  Future<void> _openExternalTest(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('打开官网失败，请稍后再试。')));
    }
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.question,
    required this.selected,
    required this.onChanged,
  });

  final int index;
  final RelationshipTestQuestion question;
  final RelationshipTestOption? selected;
  final ValueChanged<RelationshipTestOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('第 $index 题', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Text(question.prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final option in question.options) ...[
            RadioListTile<RelationshipTestOption>(
              value: option,
              groupValue: selected,
              contentPadding: EdgeInsets.zero,
              title: Text(option.label),
              onChanged: (value) {
                if (value != null) onChanged(value);
              },
            ),
            if (option != question.options.last) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}
