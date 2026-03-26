import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sweet_relationship/app/app.dart';
import 'package:sweet_relationship/app/config/env.dart';

void main() {
  Future<void> pumpReady(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));
  }

  testWidgets('renders shell entry', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SweetRelationshipApp()));
    await pumpReady(tester);

    expect(find.text(Env.hasSupabase ? '来贴贴登录' : '小莓 & 小林'), findsWidgets);
    if (Env.hasSupabase) {
      expect(find.text('发送登录链接'), findsOneWidget);
      return;
    }
    expect(find.text('恋爱控制台'), findsWidgets);
    expect(find.text('甜蜜指数💕'), findsWidgets);
    expect(find.text('本周推荐计划'), findsWidgets);
  });

  testWidgets('bottom tabs are visible', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SweetRelationshipApp()));
    await pumpReady(tester);

    expect(find.text('首页'), findsWidgets);
    expect(find.text('分享日常'), findsWidgets);
    expect(find.text('计划清单'), findsWidgets);
    expect(find.text('个人档案'), findsWidgets);
  });
}
