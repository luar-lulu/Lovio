import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/providers/app_providers.dart';
import '../shared/providers/router_provider.dart';
import 'theme/app_theme.dart';

class SweetRelationshipApp extends ConsumerWidget {
  const SweetRelationshipApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    ref.watch(calendarReminderSyncProvider);
    ref.watch(apnsPushTokenSyncProvider);
    ref.listen<AsyncValue<String>>(notificationTapPayloadProvider, (_, next) {
      final payload = next.valueOrNull;
      if (payload == null) return;
      if (payload.startsWith('voice_call_accept:')) {
        final callId = payload.split(':').last;
        router.push('/home/voice-call?autoAnswer=1&callId=$callId');
      }
    });

    return MaterialApp.router(
      title: '甜甜关系簿',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}
