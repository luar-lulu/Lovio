import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/diary_image_preview.dart';
import '../../../core/widgets/state_card.dart';
import '../../../shared/enums/record_visibility.dart';
import '../../../shared/models/diary_entry.dart';
import '../../../shared/models/weather_snapshot.dart';
import '../../../shared/providers/app_providers.dart';
import 'diary_image_picker.dart';
import 'record_form_controller.dart';

class DiaryEditPage extends ConsumerStatefulWidget {
  const DiaryEditPage({super.key, required this.diaryId});

  final String diaryId;

  @override
  ConsumerState<DiaryEditPage> createState() => _DiaryEditPageState();
}

class _DiaryEditPageState extends ConsumerState<DiaryEditPage> {
  final _contentController = TextEditingController();
  RecordVisibility _visibility = RecordVisibility.couple;
  bool _initialized = false;
  Uint8List? _imageBytes;
  String? _imageMimeType;
  String? _existingImageUrl;
  bool _clearImage = false;
  String? _locationText;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final diaryAsync = ref.watch(diaryEntryProvider(widget.diaryId));
    final actionState = ref.watch(recordFormControllerProvider);
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final weather = ref.watch(weatherSnapshotsProvider).valueOrNull;
    final today = DateTime.now();
    final day = today.day.toString().padLeft(2, '0');
    final month = _monthLabel(today.month);
    final dateFull = _fullDate(today);
    final weatherChip = _weatherChipText(weather);

    ref.listen<AsyncValue<void>>(recordFormControllerProvider, (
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

    return diaryAsync.when(
      data: (entry) {
        if (entry == null) {
          return const Scaffold(
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: StateCard(
                  title: '这篇日记找不到啦',
                  message: '可能已经被删除，暂时不能编辑咯。',
                  icon: Icons.inbox_outlined,
                ),
              ),
            ),
          );
        }

        if (!_initialized) {
          _contentController.text = entry.content;
          _visibility = entry.visibility;
          _existingImageUrl = entry.imageUrl;
          _locationText = _extractLocation(entry.tags) ?? profile?.city?.trim();
          _initialized = true;
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF7F2F5),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DiaryTopBar(
                          title: '编辑日记',
                          onBack: () => context.pop(),
                          onHistory: () =>
                              context.push('/records/diary/history'),
                          onClose: () => context.go('/records'),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Text(
                              day,
                              style: Theme.of(context).textTheme.displaySmall
                                  ?.copyWith(
                                    color: const Color(0xFFE878A1),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 52,
                                  ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  month,
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                        color: const Color(0xFF9A6E1E),
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.8,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dateFull,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1ECEF),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                weatherChip,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(color: const Color(0xFF2E676D)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.86),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: const Color(0xFFE7DFE4)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextField(
                                controller: _contentController,
                                maxLines: 8,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  hintText: '今晚一起吃饭特别温柔踏实，这种小日常要多来一点呀。',
                                ),
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              if (_imageBytes != null ||
                                  (_existingImageUrl?.isNotEmpty == true &&
                                      !_clearImage)) ...[
                                const SizedBox(height: 12),
                                DiaryImagePreview(
                                  imageBytes: _imageBytes,
                                  imageUrl: _clearImage
                                      ? null
                                      : _existingImageUrl,
                                ),
                              ],
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  InkWell(
                                    onTap: _pickImage,
                                    borderRadius: BorderRadius.circular(22),
                                    child: Container(
                                      width: 126,
                                      height: 126,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(22),
                                        border: Border.all(
                                          color: const Color(0xFFD9CDD3),
                                          style: BorderStyle.solid,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0xFFFFE4EE),
                                            ),
                                            child: const Icon(
                                              Icons.add_a_photo_rounded,
                                              color: Color(0xFFB13B6A),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '上传图片',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium
                                                ?.copyWith(
                                                  color: const Color(
                                                    0xFFB13B6A,
                                                  ),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (_imageBytes != null ||
                                      (_existingImageUrl?.isNotEmpty == true &&
                                          !_clearImage)) ...[
                                    const SizedBox(width: 12),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _imageBytes = null;
                                          _imageMimeType = null;
                                          _clearImage = true;
                                        });
                                      },
                                      child: const Text('移除图片'),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _MetaRowTile(
                          icon: Icons.favorite_rounded,
                          iconBg: const Color(0xFFFFE4AA),
                          iconColor: const Color(0xFF6C4C04),
                          title: 'VISIBILITY',
                          value: _visibility == RecordVisibility.couple
                              ? '公开可见'
                              : '仅我可见',
                          onTap: () => _openVisibilityPicker(context),
                        ),
                        const SizedBox(height: 10),
                        _MetaRowTile(
                          icon: Icons.location_on_rounded,
                          iconBg: const Color(0xFFCCF0F2),
                          iconColor: const Color(0xFF266066),
                          title: 'LOCATION',
                          value: (_locationText?.trim().isNotEmpty == true)
                              ? _locationText!.trim()
                              : '未设置定位',
                          onTap: () => _fetchRealLocation(context),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.86),
                    border: const Border(
                      top: BorderSide(color: Color(0xFFE8E1E5)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: actionState.isLoading
                              ? null
                              : () => _delete(entry.id),
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            side: const BorderSide(color: Color(0xFFD7CDD3)),
                            minimumSize: const Size.fromHeight(52),
                          ),
                          child: const Text('删除'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: actionState.isLoading
                              ? null
                              : () => _save(entry),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: const StadiumBorder(),
                            backgroundColor: const Color(0xFFB13B6A),
                          ),
                          child: Text(actionState.isLoading ? '保存中...' : '发布'),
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
      error: (error, _) => Scaffold(
        backgroundColor: const Color(0xFFF7F2F5),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: StateCard(
              title: '日记加载失败',
              message: error.toString(),
              icon: Icons.error_outline,
            ),
          ),
        ),
      ),
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF7F2F5),
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: StateCard(
              title: '正在打开编辑页',
              message: '马上就能改啦，稍等一下～',
              icon: Icons.hourglass_top_rounded,
            ),
          ),
        ),
      ),
    );
  }

  String _monthLabel(int month) {
    const labels = [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER',
    ];
    return labels[(month - 1).clamp(0, 11)];
  }

  String _fullDate(DateTime date) {
    const week = ['一', '二', '三', '四', '五', '六', '日'];
    return '${date.year}年${date.month}月${date.day}日 星期${week[date.weekday - 1]}';
  }

  String _weatherChipText(List<WeatherSnapshot>? snapshots) {
    if (snapshots == null || snapshots.isEmpty) return '☁︎ 天气加载中';
    final first = snapshots.first;
    return '☀︎ ${first.temperatureLabel} ${first.conditionLabel}';
  }

  Future<void> _openVisibilityPicker(BuildContext context) async {
    final value = await showModalBottomSheet<RecordVisibility>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('公开可见'),
              onTap: () =>
                  Navigator.of(sheetContext).pop(RecordVisibility.couple),
            ),
            ListTile(
              title: const Text('仅我可见'),
              onTap: () =>
                  Navigator.of(sheetContext).pop(RecordVisibility.self),
            ),
          ],
        ),
      ),
    );
    if (value == null) return;
    setState(() => _visibility = value);
  }

  Future<void> _delete(String id) async {
    await ref.read(recordFormControllerProvider.notifier).deleteDiary(id: id);
  }

  Future<void> _save(DiaryEntry entry) async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('日记内容不能为空哦。')));
      return;
    }

    await ref
        .read(recordFormControllerProvider.notifier)
        .updateDiary(
          id: entry.id,
          content: content,
          visibility: _visibility,
          tags: _buildTags(entry),
          imageBytes: _imageBytes,
          imageMimeType: _imageMimeType,
          clearImage: _clearImage,
        );
  }

  List<String> _buildTags(DiaryEntry entry) {
    final old = entry.tags.where((e) => !e.startsWith('location:'));
    final tags = <String>[...old];
    final location = _locationText?.trim();
    if (location != null && location.isNotEmpty) {
      tags.add('location:$location');
    }
    return tags;
  }

  String? _extractLocation(List<String> tags) {
    for (final tag in tags) {
      if (tag.startsWith('location:')) {
        return tag.substring('location:'.length).trim();
      }
    }
    return null;
  }

  Future<void> _fetchRealLocation(BuildContext context) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('定位服务未开启，请先在系统设置里打开定位。')));
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('未获得定位权限，暂时无法自动定位。')));
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      final places = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      final place = places.isNotEmpty ? places.first : null;
      final city = place?.locality ?? place?.subAdministrativeArea ?? '';
      final area = place?.subLocality ?? place?.thoroughfare ?? '';
      final nation = place?.country ?? '';
      final location = [
        city,
        area,
        nation,
      ].where((e) => e.trim().isNotEmpty).join(' · ');

      if (!mounted) return;
      setState(() {
        _locationText = location.isNotEmpty
            ? location
            : '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('定位已更新：${_locationText!}')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('定位获取失败，请稍后再试。')));
    }
  }

  Future<void> _pickImage() async {
    final picked = await pickDiaryImage();
    if (picked == null) return;
    setState(() {
      _imageBytes = picked.bytes;
      _imageMimeType = picked.mimeType;
      _clearImage = false;
    });
  }
}

class _DiaryTopBar extends StatelessWidget {
  const _DiaryTopBar({
    required this.title,
    required this.onBack,
    required this.onHistory,
    required this.onClose,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onHistory;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
          color: const Color(0xFFB13B6A),
        ),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: const Color(0xFFB13B6A),
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: onHistory,
          tooltip: '查看历史记录',
          icon: const Icon(Icons.history_rounded),
          color: const Color(0xFFB13B6A),
        ),
        IconButton(
          onPressed: onClose,
          tooltip: '关闭',
          icon: const Icon(Icons.close_rounded),
          color: const Color(0xFFB13B6A),
        ),
      ],
    );
  }
}

class _MetaRowTile extends StatelessWidget {
  const _MetaRowTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9F4F7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEADFE5)),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: const Color(0xFF8A7D83),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFB2A7AE)),
          ],
        ),
      ),
    );
  }
}
