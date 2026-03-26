import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_card.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../features/relationship/presentation/relationship_settings_controller.dart';
import '../../../shared/models/relationship.dart';
import '../../../shared/models/relationship_disconnect_request.dart';
import '../../../shared/providers/app_providers.dart';
import 'profile_data_transfer_controller.dart';
import 'profile_wallpaper_palette.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final relationshipAsync = ref.watch(currentRelationshipProvider);
    final disconnectAsync = ref.watch(currentDisconnectRequestProvider);
    final growthAsync = ref.watch(growthSnapshotProvider);
    final actionState = ref.watch(relationshipSettingsControllerProvider);
    final transferState = ref.watch(profileDataTransferControllerProvider);

    ref.listen<AsyncValue<void>>(relationshipSettingsControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        data: (_) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('伴侣设置已经更新好啦。')));
        },
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    final profile = profileAsync.valueOrNull;
    final relationship = relationshipAsync.valueOrNull;
    final disconnectRequest = disconnectAsync.valueOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F2F5),
      body: SafeArea(
        child: Column(
          children: [
            const _ProfileTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (profileAsync.isLoading)
                      const StateCard(
                        title: '正在翻你的小档案',
                        message: '资料加载中，马上就好～',
                        icon: Icons.hourglass_top_rounded,
                      )
                    else if (profileAsync.hasError)
                      StateCard(
                        title: '档案加载失败啦',
                        message: profileAsync.error.toString(),
                        icon: Icons.error_outline,
                        actionLabel: '去编辑看看',
                        onAction: () => context.push('/profile/edit'),
                      )
                    else if (profile == null)
                      StateCard(
                        title: '资料还差一点点',
                        message: '补上昵称、城市和性别，我们就能更懂你啦。',
                        icon: Icons.person_outline,
                        actionLabel: '去补资料',
                        onAction: () => context.push('/profile/edit'),
                      )
                    else
                      _ProfileHeroCard(
                        nickname: profile.nickname,
                        avatarUrl: profile.avatarUrl,
                        city: profile.city,
                        gender: _genderLabel(profile.gender),
                        birthday: profile.birthday,
                        wallpaperUrl: profile.wallpaperUrl,
                        onEdit: () => context.push('/profile/edit'),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _PartnerMiniCard(
                            relationship: relationship,
                            currentProfileId: profile?.id,
                            disconnectRequest: disconnectRequest,
                            isBusy: actionState.isLoading,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _AnniversaryMiniCard(
                            relationship: relationship,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    growthAsync.when(
                      data: (growth) => growth == null
                          ? const StateCard(
                              title: '成长档案还没点亮',
                              message: '写下第一条记录后，这里就会开始涨经验值啦。',
                              icon: Icons.auto_awesome_outlined,
                            )
                          : _GrowthPanelCard(
                              level: growth.level,
                              levelTitle: growth.levelTitle,
                              totalPoints: growth.totalPoints,
                              pointsToNextLevel: growth.pointsToNextLevel,
                              progress: growth.progress,
                            ),
                      error: (error, _) => StateCard(
                        title: '成长档案加载失败',
                        message: error.toString(),
                        icon: Icons.error_outline,
                      ),
                      loading: () => const StateCard(
                        title: '成长值正在加载',
                        message: '马上就把你们最近的甜甜努力算好～',
                        icon: Icons.hourglass_top_rounded,
                      ),
                    ),
                    if (relationship != null && disconnectRequest != null) ...[
                      const SizedBox(height: 12),
                      _DisconnectNoticeCard(
                        relationship: relationship,
                        request: disconnectRequest,
                        currentProfileId: profile?.id,
                      ),
                    ],
                    const SizedBox(height: 12),
                    _ProfileMenuTile(
                      title: '数据备份与恢复',
                      icon: Icons.cloud_sync_rounded,
                      iconBg: const Color(0xFFD9F1F2),
                      iconColor: const Color(0xFF2E676D),
                      onTap: transferState.isLoading
                          ? null
                          : () => context.push('/profile/data-transfer'),
                    ),
                    const SizedBox(height: 10),
                    _ProfileMenuTile(
                      title: 'AI 设置',
                      icon: Icons.auto_awesome_rounded,
                      iconBg: const Color(0xFFFFE4EE),
                      iconColor: const Color(0xFFB13B6A),
                      onTap: () => context.push('/profile/ai-settings'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _genderLabel(String? gender) {
    return switch (gender) {
      'female' => '女生',
      'male' => '男生',
      _ => '保密',
    };
  }
}

class _ProfileTopBar extends StatelessWidget {
  const _ProfileTopBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '个人档案',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: const Color(0xFFB13B6A),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.nickname,
    required this.avatarUrl,
    required this.city,
    required this.gender,
    required this.birthday,
    required this.wallpaperUrl,
    required this.onEdit,
  });

  final String nickname;
  final String? avatarUrl;
  final String? city;
  final String gender;
  final String? birthday;
  final String? wallpaperUrl;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: isCustomImageUrl(wallpaperUrl)
            ? null
            : LinearGradient(colors: wallpaperOptionFor(wallpaperUrl).colors),
        image: isCustomImageUrl(wallpaperUrl)
            ? DecorationImage(
                image: NetworkImage(wallpaperUrl!),
                fit: BoxFit.cover,
                opacity: 0.3,
              )
            : null,
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Stack(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 43,
                  backgroundColor: const Color(0xFFFFE6EC),
                  backgroundImage: _avatarImage(avatarUrl),
                  child: _avatarImage(avatarUrl) == null
                      ? Text(
                          (avatarUrl?.trim().isNotEmpty == true)
                              ? avatarUrl!.trim().characters.first
                              : '✨',
                          style: const TextStyle(fontSize: 30),
                        )
                      : null,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFFB13B6A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            nickname,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              _TagChip(
                text: gender,
                fg: const Color(0xFFB13B6A),
                bg: const Color(0xFFFFE4EE),
              ),
              _TagChip(
                text: city?.trim().isNotEmpty == true ? city!.trim() : '未设置城市',
                fg: const Color(0xFF8A6316),
                bg: const Color(0xFFFFEEC9),
              ),
              _TagChip(
                text: _birthdayLabel(birthday),
                fg: const Color(0xFF2E676D),
                bg: const Color(0xFFDDF2F4),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ImageProvider? _avatarImage(String? avatar) {
    final value = avatar?.trim() ?? '';
    if (value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('data:image/')) {
      return NetworkImage(value);
    }
    return null;
  }

  String _birthdayLabel(String? value) {
    final raw = value?.trim() ?? '';
    return raw.isEmpty ? '生日未设置' : raw;
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.text, required this.fg, required this.bg});

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PartnerMiniCard extends ConsumerWidget {
  const _PartnerMiniCard({
    required this.relationship,
    required this.currentProfileId,
    required this.disconnectRequest,
    required this.isBusy,
  });

  final Relationship? relationship;
  final String? currentProfileId;
  final RelationshipDisconnectRequest? disconnectRequest;
  final bool isBusy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partner = relationship?.members
        .where((m) => m.userProfileId != currentProfileId)
        .toList();
    final partnerName = partner?.isNotEmpty == true
        ? partner!.first.nickname
        : '等待加入';
    final partnerAvatar = partner?.isNotEmpty == true
        ? partner!.first.avatarUrl
        : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2EDF1),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Align(
            alignment: Alignment.topRight,
            child: Icon(Icons.favorite_rounded, color: Color(0xFFE59AB2)),
          ),
          Center(
            child: CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0xFFE9DCCB),
              backgroundImage: _avatarImage(partnerAvatar),
              child: _avatarImage(partnerAvatar) == null
                  ? Text(
                      partnerAvatar?.trim().isNotEmpty == true
                          ? partnerAvatar!.trim().characters.first
                          : '🐻',
                      style: const TextStyle(fontSize: 26),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          const Center(child: Text('我的另一半')),
          const SizedBox(height: 2),
          Center(
            child: Text(
              partnerName,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              onPressed: isBusy
                  ? null
                  : () => _openPartnerActions(
                      context: context,
                      ref: ref,
                      relationship: relationship,
                      disconnectRequest: disconnectRequest,
                    ),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: const Text('查看详情'),
            ),
          ),
        ],
      ),
    );
  }

  ImageProvider? _avatarImage(String? avatar) {
    final value = avatar?.trim() ?? '';
    if (value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('data:image/')) {
      return NetworkImage(value);
    }
    return null;
  }

  String _genderLabel(String? value) {
    return switch (value) {
      'female' => '女生',
      'male' => '男生',
      _ => '性别未设置',
    };
  }

  String _cityLabel(String? value) {
    final raw = value?.trim() ?? '';
    return raw.isEmpty ? '地区未设置' : raw;
  }

  String _birthdayLabel(String? value) {
    final raw = value?.trim() ?? '';
    return raw.isEmpty ? '生日未设置' : raw;
  }

  Future<void> _openPartnerActions({
    required BuildContext context,
    required WidgetRef ref,
    required Relationship? relationship,
    required RelationshipDisconnectRequest? disconnectRequest,
  }) async {
    if (relationship == null || relationship.members.length < 2) {
      context.go('/relationship/onboarding');
      return;
    }
    final partnerMember = relationship.members
        .where((m) => m.userProfileId != currentProfileId)
        .toList()
        .first;
    final partnerName = partnerMember.nickname;
    final isRequester =
        disconnectRequest?.requesterProfileId == currentProfileId;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.favorite_outline),
              title: Text('伴侣：$partnerName'),
              subtitle: Text(
                '${_genderLabel(partnerMember.gender)} · ${_cityLabel(partnerMember.city)} · ${_birthdayLabel(partnerMember.birthday)}',
              ),
            ),
            const Divider(height: 1),
            if (disconnectRequest == null)
              ListTile(
                leading: const Icon(Icons.link_off_rounded),
                title: const Text('申请解除伴侣关系'),
                subtitle: const Text('会先通知对方，并进入 3 天冷静期。'),
                onTap: () => Navigator.of(sheetContext).pop('request'),
              )
            else if (!disconnectRequest.canConfirmNow && isRequester)
              ListTile(
                leading: const Icon(Icons.undo_rounded),
                title: const Text('撤销解除申请'),
                subtitle: Text(disconnectRequest.cooldownCountdownLabel),
                onTap: () => Navigator.of(sheetContext).pop('cancel'),
              )
            else if (disconnectRequest.canConfirmNow && isRequester)
              ListTile(
                leading: const Icon(Icons.warning_amber_rounded),
                title: const Text('确认解除关系'),
                subtitle: const Text('冷静期已满，再确认一次就会正式解除。'),
                onTap: () => Navigator.of(sheetContext).pop('confirm'),
              )
            else
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: const Text('冷静期进行中'),
                subtitle: Text(
                  isRequester
                      ? '等满 3 天后，你才能再次确认解除。'
                      : '这次解除申请由对方发起，只有对方可以撤回或最终确认。',
                ),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == 'request') {
      await ref
          .read(relationshipSettingsControllerProvider.notifier)
          .requestDisconnect();
      return;
    }
    if (disconnectRequest == null) return;
    if (action == 'cancel') {
      await ref
          .read(relationshipSettingsControllerProvider.notifier)
          .cancelDisconnectRequest(disconnectRequest.id);
      return;
    }
    if (action == 'confirm') {
      await ref
          .read(relationshipSettingsControllerProvider.notifier)
          .confirmDisconnectRequest(disconnectRequest.id);
    }
  }
}

class _AnniversaryMiniCard extends StatelessWidget {
  const _AnniversaryMiniCard({required this.relationship});

  final Relationship? relationship;

  @override
  Widget build(BuildContext context) {
    final days = relationship?.relationshipDays ?? 0;
    final since = relationship == null
        ? '--'
        : '${relationship!.startDate.year}.${relationship!.startDate.month.toString().padLeft(2, '0')}.${relationship!.startDate.day.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFA82AD),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFF59002B)),
              const SizedBox(width: 4),
              Text(
                '相爱时刻',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: const Color(0xFF59002B),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$days',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontSize: 52,
                  color: const Color(0xFF59002B),
                  fontWeight: FontWeight.w900,
                  height: 0.95,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '天',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF59002B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Since $since',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: const Color(0xFF59002B)),
          ),
        ],
      ),
    );
  }
}

class _GrowthPanelCard extends StatelessWidget {
  const _GrowthPanelCard({
    required this.level,
    required this.levelTitle,
    required this.totalPoints,
    required this.pointsToNextLevel,
    required this.progress,
  });

  final int level;
  final String levelTitle;
  final int totalPoints;
  final int pointsToNextLevel;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2EDF1),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '当前成就等级',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: const Color(0xFF7A7076),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                'Lv.$level $levelTitle',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 12,
              backgroundColor: const Color(0xFFE8D3DB),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFE46798)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$totalPoints / ${totalPoints + pointsToNextLevel} EXP    距离下一级还差 $pointsToNextLevel 积分',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: const Color(0xFF7A7076),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.title,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9F4F7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFAEA3AA)),
          ],
        ),
      ),
    );
  }
}

class _DisconnectNoticeCard extends StatelessWidget {
  const _DisconnectNoticeCard({
    required this.relationship,
    required this.request,
    required this.currentProfileId,
  });

  final Relationship relationship;
  final RelationshipDisconnectRequest request;
  final String? currentProfileId;

  @override
  Widget build(BuildContext context) {
    final partnerName = relationship.members.length > 1
        ? relationship.members[1].nickname
        : '对方';
    final isRequester = request.requesterProfileId == currentProfileId;

    return SweetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isRequester ? '解除申请已发出' : '伴侣关系提醒',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isRequester
                ? '你已经向 $partnerName 发出了解除申请。系统已经通知对方，现在进入 3 天冷静期。'
                : '$partnerName 向你发起了解除伴侣关系申请。现在正在冷静期内，只有对方可以撤回或最终确认。',
          ),
          const SizedBox(height: 8),
          Text(
            request.canConfirmNow
                ? (isRequester
                      ? '冷静期已结束。如果你还是想解除，现在可以去伴侣设置里做最后确认。'
                      : '冷静期已经结束，现在只等对方是否做最后确认。')
                : '距离可最终确认 ${request.cooldownCountdownLabel}。',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: const Color(0xFFE48393)),
          ),
          const SizedBox(height: 12),
          _CooldownProgress(request: request, doneLabel: '可以最终确认啦'),
        ],
      ),
    );
  }
}

class _CooldownProgress extends StatelessWidget {
  const _CooldownProgress({required this.request, required this.doneLabel});

  final RelationshipDisconnectRequest request;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    final badgeText = request.canConfirmNow
        ? doneLabel
        : request.cooldownCountdownLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: request.cooldownProgress,
                  minHeight: 10,
                  backgroundColor: const Color(0xFFF6D6D4),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFE48393)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEF2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badgeText,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: const Color(0xFFE48393),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          request.canConfirmNow
              ? '进度 100%，现在只差最后一次确认。'
              : '进度 ${(request.cooldownProgress * 100).round()}%，这段时间里先别急着做决定。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
