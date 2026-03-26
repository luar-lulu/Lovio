import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/providers/app_providers.dart';
import 'profile_edit_controller.dart';
import 'profile_wallpaper_palette.dart';

class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});

  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  static const _avatarOptions = ['🍓', '🐻', '🐰', '🌷', '🌙', '✨'];
  static const _imageTypeGroup = XTypeGroup(
    label: 'images',
    extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
  );

  static const Map<String, List<String>> _provinceCities = {
    '上海市': ['上海市'],
    '北京市': ['北京市'],
    '浙江省': ['杭州市', '宁波市', '温州市', '嘉兴市', '绍兴市'],
    '江苏省': ['南京市', '苏州市', '无锡市', '常州市', '南通市'],
    '广东省': ['广州市', '深圳市', '珠海市', '东莞市', '佛山市'],
    '四川省': ['成都市', '绵阳市', '乐山市', '宜宾市'],
    '湖北省': ['武汉市', '宜昌市', '襄阳市'],
    '湖南省': ['长沙市', '株洲市', '岳阳市'],
  };

  final _nicknameController = TextEditingController();
  final _cityController = TextEditingController();
  final _birthdayController = TextEditingController();
  bool _initialized = false;
  String _avatar = '🍓';
  String? _gender;
  String _wallpaperValue = profileWallpaperOptions.first.id;

  Uint8List? _avatarUploadBytes;
  String? _avatarUploadMime;
  Uint8List? _wallpaperUploadBytes;
  String? _wallpaperUploadMime;

  int _selectedProvinceIndex = 0;
  int _selectedCityIndex = 0;

  @override
  void dispose() {
    _nicknameController.dispose();
    _cityController.dispose();
    _birthdayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final actionState = ref.watch(profileEditControllerProvider);

    ref.listen<AsyncValue<void>>(profileEditControllerProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading != true) return;
      next.whenOrNull(
        data: (_) {
          if (mounted) context.pop();
        },
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
      );
    });

    final profile = profileAsync.valueOrNull;
    if (!_initialized && profile != null) {
      _nicknameController.text = profile.nickname;
      _cityController.text = profile.city ?? '';
      _avatar = profile.avatarUrl?.isNotEmpty == true
          ? profile.avatarUrl!
          : '🍓';
      _gender = profile.gender;
      _birthdayController.text = profile.birthday ?? '';
      _wallpaperValue = isCustomImageUrl(profile.wallpaperUrl)
          ? profile.wallpaperUrl!
          : wallpaperOptionFor(profile.wallpaperUrl).id;
      _initialized = true;
    }

    return SweetScaffold(
      title: '编辑小档案',
      body: SweetCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('换个头像吧', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFFFE6EC),
                  backgroundImage: _avatarPreviewImageProvider,
                  child: _avatarPreviewImageProvider == null
                      ? Text(_avatar, style: const TextStyle(fontSize: 24))
                      : null,
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: actionState.isLoading
                      ? null
                      : _pickAvatarFromGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('从图库上传'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final option in _avatarOptions)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: actionState.isLoading
                        ? null
                        : () => setState(() {
                            _avatar = option;
                            _avatarUploadBytes = null;
                            _avatarUploadMime = null;
                          }),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor:
                          _avatar == option && _avatarUploadBytes == null
                          ? const Color(0xFFE48393)
                          : const Color(0xFFFFE6EC),
                      child: Text(option, style: const TextStyle(fontSize: 22)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('换个壁纸', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient:
                    _wallpaperUploadBytes == null &&
                        !isCustomImageUrl(_wallpaperValue)
                    ? LinearGradient(
                        colors: wallpaperOptionFor(_wallpaperValue).colors,
                      )
                    : null,
                image: _wallpaperPreviewImageProvider == null
                    ? null
                    : DecorationImage(
                        image: _wallpaperPreviewImageProvider!,
                        fit: BoxFit.cover,
                      ),
                border: Border.all(color: const Color(0xFFF3D9DE)),
              ),
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isCustomImageUrl(_wallpaperValue) ||
                          _wallpaperUploadBytes != null
                      ? '自定义壁纸'
                      : wallpaperOptionFor(_wallpaperValue).label,
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: actionState.isLoading
                  ? null
                  : _pickWallpaperFromGallery,
              icon: const Icon(Icons.image_outlined),
              label: const Text('从图库上传壁纸'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final option in profileWallpaperOptions)
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: actionState.isLoading
                        ? null
                        : () => setState(() {
                            _wallpaperValue = option.id;
                            _wallpaperUploadBytes = null;
                            _wallpaperUploadMime = null;
                          }),
                    child: Container(
                      width: 112,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(colors: option.colors),
                        border: Border.all(
                          color:
                              _wallpaperValue == option.id &&
                                  _wallpaperUploadBytes == null
                              ? const Color(0xFFE48393)
                              : const Color(0xFFF3D9DE),
                          width:
                              _wallpaperValue == option.id &&
                                  _wallpaperUploadBytes == null
                              ? 2
                              : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            option.previewEmoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                          const SizedBox(height: 8),
                          Text(option.label),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nicknameController,
              decoration: const InputDecoration(
                labelText: '昵称',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cityController,
              readOnly: true,
              onTap: actionState.isLoading ? null : _openCityPicker,
              decoration: const InputDecoration(
                labelText: '城市（省市联动）',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _birthdayController,
              readOnly: true,
              onTap: actionState.isLoading ? null : _pickBirthday,
              decoration: const InputDecoration(
                labelText: '生日',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_month_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Text('性别', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<String?>(
              segments: const [
                ButtonSegment<String?>(value: 'female', label: Text('女生')),
                ButtonSegment<String?>(value: 'male', label: Text('男生')),
                ButtonSegment<String?>(value: 'other', label: Text('保密')),
              ],
              selected: {_gender ?? 'other'},
              onSelectionChanged: (selection) {
                setState(() {
                  _gender = selection.first == 'other' ? null : selection.first;
                });
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: actionState.isLoading ? null : _save,
                child: Text(actionState.isLoading ? '保存中...' : '保存资料'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider? get _avatarPreviewImageProvider {
    if (_avatarUploadBytes != null) {
      return MemoryImage(_avatarUploadBytes!);
    }
    if (isCustomImageUrl(_avatar)) {
      return NetworkImage(_avatar);
    }
    return null;
  }

  ImageProvider? get _wallpaperPreviewImageProvider {
    if (_wallpaperUploadBytes != null) {
      return MemoryImage(_wallpaperUploadBytes!);
    }
    if (isCustomImageUrl(_wallpaperValue)) {
      return NetworkImage(_wallpaperValue);
    }
    return null;
  }

  Future<void> _pickAvatarFromGallery() async {
    final file = await openFile(acceptedTypeGroups: const [_imageTypeGroup]);
    if (!mounted || file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted || bytes.isEmpty) return;

    setState(() {
      _avatarUploadBytes = bytes;
      _avatarUploadMime = _guessMimeByName(file.name);
    });
  }

  Future<void> _pickWallpaperFromGallery() async {
    final file = await openFile(acceptedTypeGroups: const [_imageTypeGroup]);
    if (!mounted || file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted || bytes.isEmpty) return;

    setState(() {
      _wallpaperUploadBytes = bytes;
      _wallpaperUploadMime = _guessMimeByName(file.name);
    });
  }

  List<String> get _provinceList => _provinceCities.keys.toList();

  List<String> _citiesOfProvince(int provinceIndex) {
    final safeIndex = provinceIndex.clamp(0, _provinceList.length - 1);
    final key = _provinceList[safeIndex];
    return _provinceCities[key] ?? const [];
  }

  Future<void> _openCityPicker() async {
    final provinces = _provinceList;
    var tempProvince = _selectedProvinceIndex;
    var tempCity = _selectedCityIndex;

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final cities = _citiesOfProvince(tempProvince);
            if (cities.isEmpty) {
              return const SizedBox.shrink();
            }
            if (tempCity >= cities.length) tempCity = 0;

            return SafeArea(
              child: SizedBox(
                height: 320,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text('取消'),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              final selectedProvince = provinces[tempProvince];
                              final selectedCity = cities[tempCity];
                              setState(() {
                                _selectedProvinceIndex = tempProvince;
                                _selectedCityIndex = tempCity;
                                _cityController.text =
                                    '$selectedProvince · $selectedCity';
                              });
                              Navigator.of(sheetContext).pop();
                            },
                            child: const Text('确定'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoPicker(
                              itemExtent: 38,
                              scrollController: FixedExtentScrollController(
                                initialItem: tempProvince,
                              ),
                              onSelectedItemChanged: (index) {
                                setSheetState(() {
                                  tempProvince = index;
                                  tempCity = 0;
                                });
                              },
                              children: [
                                for (final p in provinces)
                                  Center(child: Text(p)),
                              ],
                            ),
                          ),
                          Expanded(
                            child: CupertinoPicker(
                              itemExtent: 38,
                              scrollController: FixedExtentScrollController(
                                initialItem: tempCity,
                              ),
                              onSelectedItemChanged: (index) {
                                setSheetState(() => tempCity = index);
                              },
                              children: [
                                for (final c in cities) Center(child: Text(c)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _guessMimeByName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Future<void> _save() async {
    final nickname = _nicknameController.text.trim();
    if (nickname.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('昵称不能为空哦。')));
      return;
    }

    await ref
        .read(profileEditControllerProvider.notifier)
        .saveProfile(
          nickname: nickname,
          city: _cityController.text,
          avatar: _avatar,
          avatarImageBytes: _avatarUploadBytes,
          avatarImageMimeType: _avatarUploadMime,
          gender: _gender,
          birthday: _birthdayController.text.trim().isEmpty
              ? null
              : _birthdayController.text.trim(),
          wallpaperId: _wallpaperValue,
          wallpaperImageBytes: _wallpaperUploadBytes,
          wallpaperImageMimeType: _wallpaperUploadMime,
        );
  }

  Future<void> _pickBirthday() async {
    final initial =
        _parseBirthday(_birthdayController.text) ?? DateTime(2000, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950, 1, 1),
      lastDate: DateTime.now(),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _birthdayController.text = _formatDate(picked);
    });
  }

  DateTime? _parseBirthday(String value) {
    final raw = value.trim();
    if (raw.isEmpty) return null;
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
