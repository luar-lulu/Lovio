import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_providers.dart';

final relationshipSettingsControllerProvider =
    AutoDisposeAsyncNotifierProvider<RelationshipSettingsController, void>(
      RelationshipSettingsController.new,
    );

class RelationshipSettingsController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> requestDisconnect() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(relationshipRepositoryProvider).requestDisconnect();
      _refresh();
    });
  }

  Future<void> cancelDisconnectRequest(String requestId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(relationshipRepositoryProvider)
          .cancelDisconnectRequest(requestId);
      _refresh();
    });
  }

  Future<void> confirmDisconnectRequest(String requestId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(relationshipRepositoryProvider)
          .confirmDisconnectRequest(requestId);
      _refresh();
    });
  }

  void _refresh() {
    ref.invalidate(currentRelationshipProvider);
    ref.invalidate(currentDisconnectRequestProvider);
    ref.invalidate(homeDashboardProvider);
  }
}
