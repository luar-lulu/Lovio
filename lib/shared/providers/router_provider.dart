import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config/env.dart';
import '../../app/router/app_router.dart';
import 'app_providers.dart';

final _rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>((ref) {
  return GlobalKey<NavigatorState>();
});

final routerProvider = Provider<GoRouter>((ref) {
  final navigatorKey = ref.watch(_rootNavigatorKeyProvider);
  final session = ref.watch(currentSessionProvider);
  final profileAsync = ref.watch(currentUserProfileProvider);
  final relationshipAsync = ref.watch(currentRelationshipProvider);

  return AppRouter.build(
    navigatorKey: navigatorKey,
    redirect: (context, state) {
      if (!Env.hasSupabase) return null;

      final location = state.matchedLocation;
      final onSignIn = location == '/auth/sign-in';
      final onOnboarding = location == '/relationship/onboarding';

      if (session == null) {
        return onSignIn ? null : '/auth/sign-in';
      }

      if (profileAsync.isLoading || relationshipAsync.isLoading) {
        return null;
      }

      final profile = profileAsync.valueOrNull;
      final relationship = relationshipAsync.valueOrNull;
      final needsOnboarding = profile == null || relationship == null;

      if (needsOnboarding) {
        return onOnboarding ? null : '/relationship/onboarding';
      }

      if (onSignIn || onOnboarding) {
        return '/home';
      }

      return null;
    },
  );
});
