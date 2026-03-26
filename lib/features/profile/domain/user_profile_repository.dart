import '../../../shared/models/user_profile.dart';

abstract class UserProfileRepository {
  Future<UserProfile?> getCurrentProfile();

  Future<UserProfile> saveProfile(UserProfile profile);

  Future<String> uploadAvatarImage({
    required List<int> bytes,
    required String mimeType,
  });

  Future<String> uploadWallpaperImage({
    required List<int> bytes,
    required String mimeType,
  });
}
