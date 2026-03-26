import '../../../shared/models/user_profile.dart';
import '../domain/user_profile_repository.dart';
import 'dart:convert';

class FakeUserProfileRepository implements UserProfileRepository {
  UserProfile _profile = const UserProfile(
    id: 'profile_mei',
    authUserId: 'auth_mei',
    nickname: '小莓',
    timezone: 'Asia/Shanghai',
    avatarUrl: '🍓',
    city: '上海',
    gender: 'female',
    birthday: '2000-05-20',
  );

  @override
  Future<UserProfile?> getCurrentProfile() async => _profile;

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async {
    _profile = profile;
    return _profile;
  }

  @override
  Future<String> uploadAvatarImage({
    required List<int> bytes,
    required String mimeType,
  }) async {
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }

  @override
  Future<String> uploadWallpaperImage({
    required List<int> bytes,
    required String mimeType,
  }) async {
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }
}
