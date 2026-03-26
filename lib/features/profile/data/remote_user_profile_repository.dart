import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';

import '../../../shared/models/user_profile.dart';
import '../domain/user_profile_repository.dart';

class RemoteUserProfileRepository implements UserProfileRepository {
  const RemoteUserProfileRepository(this._client);

  final SupabaseClient _client;
  static const _profileMediaBucket = 'profile-media';

  @override
  Future<UserProfile?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final row = await _client
        .from('user_profiles')
        .select()
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (row == null) return null;
    return _fromMap(row);
  }

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('No authenticated user found.');
    }

    final payload = <String, dynamic>{
      'auth_user_id': user.id,
      'nickname': profile.nickname,
      'city': profile.city,
      'avatar_url': profile.avatarUrl,
      'gender': profile.gender,
      'birthday': profile.birthday,
      'wallpaper_url': profile.wallpaperUrl,
      'timezone': profile.timezone,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (profile.id.isNotEmpty) {
      payload['id'] = profile.id;
    }

    final row = await _client
        .from('user_profiles')
        .upsert(payload, onConflict: 'auth_user_id')
        .select()
        .single();

    return _fromMap(row);
  }

  UserProfile _fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      authUserId: map['auth_user_id'] as String,
      nickname: map['nickname'] as String,
      timezone: map['timezone'] as String? ?? 'Asia/Shanghai',
      avatarUrl: map['avatar_url'] as String?,
      city: map['city'] as String?,
      gender: map['gender'] as String?,
      birthday: map['birthday'] as String?,
      wallpaperUrl: map['wallpaper_url'] as String?,
    );
  }

  @override
  Future<String> uploadAvatarImage({
    required List<int> bytes,
    required String mimeType,
  }) async {
    return _uploadProfileMedia(
      bytes: bytes,
      mimeType: mimeType,
      prefix: 'avatar',
    );
  }

  @override
  Future<String> uploadWallpaperImage({
    required List<int> bytes,
    required String mimeType,
  }) async {
    return _uploadProfileMedia(
      bytes: bytes,
      mimeType: mimeType,
      prefix: 'wallpaper',
    );
  }

  Future<String> _uploadProfileMedia({
    required List<int> bytes,
    required String mimeType,
    required String prefix,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('请先登录后再上传。');
    if (bytes.isEmpty) throw StateError('上传内容为空，换一张图再试试。');

    final extension = _extensionByMime(mimeType);
    final path =
        '$prefix/${user.id}/${DateTime.now().millisecondsSinceEpoch}.$extension';

    await _client.storage
        .from(_profileMediaBucket)
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(contentType: mimeType, upsert: true),
        );
    return _client.storage.from(_profileMediaBucket).getPublicUrl(path);
  }

  String _extensionByMime(String mimeType) {
    final normalized = mimeType.toLowerCase();
    if (normalized.contains('png')) return 'png';
    if (normalized.contains('webp')) return 'webp';
    if (normalized.contains('gif')) return 'gif';
    if (normalized.contains('heic')) return 'heic';
    return 'jpg';
  }
}
