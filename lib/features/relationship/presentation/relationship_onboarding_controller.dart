import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/user_profile.dart';
import '../../../shared/providers/app_providers.dart';

final relationshipOnboardingControllerProvider =
    AutoDisposeAsyncNotifierProvider<RelationshipOnboardingController, void>(
      RelationshipOnboardingController.new,
    );

class RelationshipOnboardingController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> createRelationship({
    required String nickname,
    required String city,
    required DateTime startDate,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final profileRepository = ref.read(userProfileRepositoryProvider);
      final relationshipRepository = ref.read(relationshipRepositoryProvider);
      final session = ref.read(currentSessionProvider);
      if (session == null) {
        throw StateError('请先登录，再创建关系哦。');
      }

      final existing = await profileRepository.getCurrentProfile();
      await profileRepository.saveProfile(
        UserProfile(
          id: existing?.id ?? '',
          authUserId: session.user.id,
          nickname: nickname,
          timezone: existing?.timezone ?? 'Asia/Shanghai',
          city: city.isEmpty ? null : city,
          avatarUrl: existing?.avatarUrl,
          wallpaperUrl: existing?.wallpaperUrl,
        ),
      );

      await relationshipRepository.createRelationship(startDate: startDate);
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(currentRelationshipProvider);
    });
  }

  Future<void> joinRelationship({
    required String nickname,
    required String city,
    required String inviteCode,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final profileRepository = ref.read(userProfileRepositoryProvider);
      final relationshipRepository = ref.read(relationshipRepositoryProvider);
      final session = ref.read(currentSessionProvider);
      if (session == null) {
        throw StateError('请先登录，再加入关系哦。');
      }

      final existing = await profileRepository.getCurrentProfile();
      await profileRepository.saveProfile(
        UserProfile(
          id: existing?.id ?? '',
          authUserId: session.user.id,
          nickname: nickname,
          timezone: existing?.timezone ?? 'Asia/Shanghai',
          city: city.isEmpty ? null : city,
          avatarUrl: existing?.avatarUrl,
          wallpaperUrl: existing?.wallpaperUrl,
        ),
      );

      await relationshipRepository.joinRelationship(inviteCode: inviteCode);
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(currentRelationshipProvider);
    });
  }
}
