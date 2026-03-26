import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/user_profile.dart';
import '../../../shared/providers/app_providers.dart';

final profileEditControllerProvider =
    AutoDisposeAsyncNotifierProvider<ProfileEditController, void>(
      ProfileEditController.new,
    );

class ProfileEditController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> saveProfile({
    required String nickname,
    required String city,
    required String avatar,
    List<int>? avatarImageBytes,
    String? avatarImageMimeType,
    required String? gender,
    required String? birthday,
    required String wallpaperId,
    List<int>? wallpaperImageBytes,
    String? wallpaperImageMimeType,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(userProfileRepositoryProvider);
      final session = ref.read(currentSessionProvider);
      if (session == null) {
        throw StateError('请先登录，再保存资料哦。');
      }

      final existing = await repository.getCurrentProfile();
      final avatarUrl = avatarImageBytes != null && avatarImageMimeType != null
          ? await repository.uploadAvatarImage(
              bytes: avatarImageBytes,
              mimeType: avatarImageMimeType,
            )
          : avatar;
      final wallpaperUrl =
          wallpaperImageBytes != null && wallpaperImageMimeType != null
          ? await repository.uploadWallpaperImage(
              bytes: wallpaperImageBytes,
              mimeType: wallpaperImageMimeType,
            )
          : wallpaperId;
      await repository.saveProfile(
        UserProfile(
          id: existing?.id ?? '',
          authUserId: session.user.id,
          nickname: nickname.trim(),
          city: city.trim().isEmpty ? null : city.trim(),
          timezone: existing?.timezone ?? 'Asia/Shanghai',
          avatarUrl: avatarUrl,
          gender: gender,
          birthday: birthday,
          wallpaperUrl: wallpaperUrl,
        ),
      );

      ref.invalidate(currentUserProfileProvider);
    });
  }
}
