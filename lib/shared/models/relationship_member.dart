class RelationshipMember {
  const RelationshipMember({
    required this.userProfileId,
    required this.nickname,
    required this.joinedAt,
    this.city,
    this.gender,
    this.birthday,
    this.avatarUrl,
  });

  final String userProfileId;
  final String nickname;
  final DateTime joinedAt;
  final String? city;
  final String? gender;
  final String? birthday;
  final String? avatarUrl;
}
