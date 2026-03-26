import 'package:flutter/material.dart';

class ProfileWallpaperOption {
  const ProfileWallpaperOption({
    required this.id,
    required this.label,
    required this.previewEmoji,
    required this.colors,
  });

  final String id;
  final String label;
  final String previewEmoji;
  final List<Color> colors;
}

const profileWallpaperOptions = [
  ProfileWallpaperOption(
    id: 'blush',
    label: '奶油粉',
    previewEmoji: '🌷',
    colors: [Color(0xFFFFF6F4), Color(0xFFFFE2E5)],
  ),
  ProfileWallpaperOption(
    id: 'sunrise',
    label: '杏桃日出',
    previewEmoji: '🌤',
    colors: [Color(0xFFFFF4E5), Color(0xFFFFD5B8)],
  ),
  ProfileWallpaperOption(
    id: 'mint',
    label: '薄荷云朵',
    previewEmoji: '🌿',
    colors: [Color(0xFFF3FFF9), Color(0xFFD8F5E8)],
  ),
  ProfileWallpaperOption(
    id: 'lavender',
    label: '晚安小紫',
    previewEmoji: '🌙',
    colors: [Color(0xFFF8F3FF), Color(0xFFE5D8FF)],
  ),
  ProfileWallpaperOption(
    id: 'sky',
    label: '晴空汽水',
    previewEmoji: '🫧',
    colors: [Color(0xFFF3FBFF), Color(0xFFD8EEFF)],
  ),
];

ProfileWallpaperOption wallpaperOptionFor(String? id) {
  return profileWallpaperOptions.firstWhere(
    (item) => item.id == id,
    orElse: () => profileWallpaperOptions.first,
  );
}

bool isCustomImageUrl(String? value) {
  final raw = value?.trim().toLowerCase() ?? '';
  return raw.startsWith('http://') ||
      raw.startsWith('https://') ||
      raw.startsWith('data:image/');
}
