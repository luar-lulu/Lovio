import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SweetScaffold extends StatelessWidget {
  const SweetScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.showBackButton,
    this.showHeader = true,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final bool? showBackButton;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final canPop = GoRouter.of(context).canPop();
    final shouldShowBack = showBackButton ?? canPop;
    final parentScaffold = Scaffold.maybeOf(context);

    final content = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF6F2F5), Color(0xFFF6F2F5), Color(0xFFF6F2F5)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        top: parentScaffold == null,
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showHeader)
                SizedBox(
                  height: 60,
                  child: Row(
                    children: [
                      if (shouldShowBack)
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          tooltip: '返回',
                        ),
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      if (actions != null) ...actions!,
                    ],
                  ),
                ),
              if (showHeader) const SizedBox(height: 10),
              body,
            ],
          ),
        ),
      ),
    );

    if (parentScaffold != null) {
      return content;
    }

    return Scaffold(body: content);
  }
}
