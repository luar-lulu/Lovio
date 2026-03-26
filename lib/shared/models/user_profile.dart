class UserProfile {
  const UserProfile({
    required this.id,
    required this.authUserId,
    required this.nickname,
    required this.timezone,
    this.avatarUrl,
    this.city,
    this.gender,
    this.wallpaperUrl,
    this.birthday,
  });

  final String id;
  final String authUserId;
  final String nickname;
  final String timezone;
  final String? avatarUrl;
  final String? city;
  final String? gender;
  final String? wallpaperUrl;
  final String? birthday;

  UserProfile copyWith({
    String? nickname,
    String? timezone,
    String? avatarUrl,
    String? city,
    String? gender,
    String? wallpaperUrl,
    String? birthday,
  }) {
    return UserProfile(
      id: id,
      authUserId: authUserId,
      nickname: nickname ?? this.nickname,
      timezone: timezone ?? this.timezone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      city: city ?? this.city,
      gender: gender ?? this.gender,
      wallpaperUrl: wallpaperUrl ?? this.wallpaperUrl,
      birthday: birthday ?? this.birthday,
    );
  }
}
