import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/enums/record_visibility.dart';
import '../../../shared/providers/app_providers.dart';

final recordFormControllerProvider =
    AutoDisposeAsyncNotifierProvider<RecordFormController, void>(
      RecordFormController.new,
    );

class RecordFormController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> saveDiary({
    required String content,
    required RecordVisibility visibility,
    required List<String> tags,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(recordRepositoryProvider)
          .createDiaryEntry(
            content: content,
            visibility: visibility,
            tags: tags,
            imageBytes: imageBytes,
            imageMimeType: imageMimeType,
          );
      ref.invalidate(diaryEntriesProvider);
      ref.invalidate(homeDashboardProvider);
      ref.invalidate(growthSnapshotProvider);
    });
  }

  Future<void> saveMood({
    required String moodKey,
    required RecordVisibility visibility,
    String? note,
    String? customLabel,
    List<int>? audioBytes,
    String? audioMimeType,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(recordRepositoryProvider)
          .createMoodEntry(
            moodKey: moodKey,
            visibility: visibility,
            note: note,
            customLabel: customLabel,
            audioBytes: audioBytes,
            audioMimeType: audioMimeType,
          );
      ref.invalidate(moodEntriesProvider);
      ref.invalidate(todayMoodEntryProvider);
      ref.invalidate(homeDashboardProvider);
      ref.invalidate(growthSnapshotProvider);
    });
  }

  Future<void> saveWhisper({
    required String content,
    required RecordVisibility visibility,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(recordRepositoryProvider)
          .createWhisperEntry(
            content: content,
            visibility: visibility,
            imageBytes: imageBytes,
            imageMimeType: imageMimeType,
          );
      ref.invalidate(whisperEntriesProvider);
      ref.invalidate(homeDashboardProvider);
      ref.invalidate(growthSnapshotProvider);
    });
  }

  Future<void> saveMusicShare({
    required String songTitle,
    required String sourceUrl,
    required RecordVisibility visibility,
    String? note,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(recordRepositoryProvider)
          .createMusicShare(
            songTitle: songTitle,
            sourceUrl: sourceUrl,
            visibility: visibility,
            note: note,
          );
      ref.invalidate(musicSharesProvider);
      ref.invalidate(growthSnapshotProvider);
    });
  }

  Future<void> updateDiary({
    required String id,
    required String content,
    required RecordVisibility visibility,
    required List<String> tags,
    List<int>? imageBytes,
    String? imageMimeType,
    bool clearImage = false,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(recordRepositoryProvider)
          .updateDiaryEntry(
            id: id,
            content: content,
            visibility: visibility,
            tags: tags,
            imageBytes: imageBytes,
            imageMimeType: imageMimeType,
            clearImage: clearImage,
          );
      ref.invalidate(diaryEntriesProvider);
      ref.invalidate(diaryEntryProvider(id));
      ref.invalidate(homeDashboardProvider);
      ref.invalidate(growthSnapshotProvider);
    });
  }

  Future<void> deleteDiary({required String id}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(recordRepositoryProvider).deleteDiaryEntry(id);
      ref.invalidate(diaryEntriesProvider);
      ref.invalidate(diaryEntryProvider(id));
      ref.invalidate(homeDashboardProvider);
      ref.invalidate(growthSnapshotProvider);
    });
  }

  Future<void> setDiarySweetMoment({
    required String id,
    required bool isSweetMoment,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(recordRepositoryProvider)
          .setDiarySweetMoment(id: id, isSweetMoment: isSweetMoment);
      ref.invalidate(diaryEntriesProvider);
      ref.invalidate(diaryEntryProvider(id));
      ref.invalidate(homeDashboardProvider);
      ref.invalidate(aiHomeInsightProvider);
    });
  }
}
