import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/config/env.dart';
import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/providers/app_providers.dart';
import 'relationship_onboarding_controller.dart';

class RelationshipOnboardingPage extends ConsumerStatefulWidget {
  const RelationshipOnboardingPage({super.key});

  @override
  ConsumerState<RelationshipOnboardingPage> createState() =>
      _RelationshipOnboardingPageState();
}

class _RelationshipOnboardingPageState
    extends ConsumerState<RelationshipOnboardingPage> {
  final _nicknameController = TextEditingController();
  final _cityController = TextEditingController();
  final _inviteCodeController = TextEditingController();
  DateTime _startDate = DateTime.now();
  bool _createMode = true;

  @override
  void dispose() {
    _nicknameController.dispose();
    _cityController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final relationshipAsync = ref.watch(currentRelationshipProvider);
    final session = ref.watch(currentSessionProvider);
    final actionState = ref.watch(relationshipOnboardingControllerProvider);

    ref.listen<AsyncValue<void>>(relationshipOnboardingControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        data: (_) {
          if (mounted) context.go('/home');
        },
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    return SweetScaffold(
      title: '关系小绑定',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session == null
                      ? '先登录一下下，才能创建或加入双人小关系哦。'
                      : Env.hasSupabase
                      ? '你填写的资料会同步到云端，换设备也不会丢。'
                      : '当前还没连 Supabase，页面先用本地演示数据给你看。',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                relationshipAsync.when(
                  data: (relationship) {
                    if (relationship == null) {
                      return const Text('还没绑定关系，马上就能搞定啦。');
                    }

                    if (relationship.members.length < 2) {
                      return Text(
                        '邀请码 ${relationship.inviteCode} 已生成，等 ta 输入后就合体成功啦。',
                      );
                    }

                    return Text('双人绑定已完成，邀请码是：${relationship.inviteCode}');
                  },
                  error: (error, _) => Text(error.toString()),
                  loading: () => const Text('关系状态加载中...'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (relationshipAsync.valueOrNull != null) ...[
            StateCard(
              title: relationshipAsync.valueOrNull!.members.length < 2
                  ? '等另一半加入中'
                  : '绑定完成啦',
              message: relationshipAsync.valueOrNull!.members.length < 2
                  ? '把邀请码 ${relationshipAsync.valueOrNull!.inviteCode} 发给 ta，输入成功后首页和记录就会一起共享。'
                  : '你们已经牵手成功啦，可以去写日记、记心情，慢慢攒甜甜回忆。',
              icon: relationshipAsync.valueOrNull!.members.length < 2
                  ? Icons.schedule_rounded
                  : Icons.favorite_rounded,
              actionLabel: relationshipAsync.valueOrNull!.members.length < 2
                  ? null
                  : '回到首页',
              onAction: relationshipAsync.valueOrNull!.members.length < 2
                  ? null
                  : () => context.go('/home'),
            ),
            const SizedBox(height: 16),
          ],
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(value: true, label: Text('我来创建')),
                    ButtonSegment<bool>(value: false, label: Text('输入邀请码')),
                  ],
                  selected: {_createMode},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _createMode = selection.first;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nicknameController,
                  decoration: const InputDecoration(
                    labelText: '你的昵称',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: '所在城市',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                if (_createMode)
                  OutlinedButton.icon(
                    onPressed: () => _pickStartDate(context),
                    icon: const Icon(Icons.event),
                    label: Text(
                      '在一起日期：${DateFormat('yyyy-MM-dd').format(_startDate)}',
                    ),
                  )
                else
                  TextField(
                    controller: _inviteCodeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: '邀请码',
                      border: OutlineInputBorder(),
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: session == null || actionState.isLoading
                        ? null
                        : _submit,
                    child: Text(
                      actionState.isLoading
                          ? '保存中...'
                          : _createMode
                          ? '创建关系'
                          : '加入关系',
                    ),
                  ),
                ),
                if (session == null) ...[
                  const SizedBox(height: 12),
                  const Text('先去登录页完成邮箱登录，再回来绑定关系呀。'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickStartDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
    }
  }

  Future<void> _submit() async {
    final nickname = _nicknameController.text.trim();
    final city = _cityController.text.trim();
    final inviteCode = _inviteCodeController.text.trim().toUpperCase();

    if (nickname.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('昵称还没填呢，快起个可爱名字吧。')));
      return;
    }

    if (!_createMode && inviteCode.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('邀请码不能为空哦。')));
      return;
    }

    final controller = ref.read(
      relationshipOnboardingControllerProvider.notifier,
    );

    if (_createMode) {
      await controller.createRelationship(
        nickname: nickname,
        city: city,
        startDate: _startDate,
      );
      return;
    }

    await controller.joinRelationship(
      nickname: nickname,
      city: city,
      inviteCode: inviteCode,
    );
  }
}
