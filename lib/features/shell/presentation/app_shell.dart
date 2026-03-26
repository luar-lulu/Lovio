import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _tabs = [
    _ShellTab(label: '首页', icon: Icons.favorite_outline, location: '/home'),
    _ShellTab(
      label: '分享日常',
      icon: Icons.auto_awesome_rounded,
      location: '/records',
    ),
    _ShellTab(
      label: '计划清单',
      icon: Icons.event_note_rounded,
      location: '/lists',
    ),
    _ShellTab(
      label: '个人档案',
      icon: Icons.person_outline_rounded,
      location: '/profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _tabs.indexWhere(
      (tab) => location.startsWith(tab.location),
    );
    final safeIndex = currentIndex < 0 ? 0 : currentIndex;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: child),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              decoration: const BoxDecoration(
                color: Color(0xFFFFFFFF),
                border: Border(top: BorderSide(color: Color(0xFFEFE6EA))),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Expanded(
                      child: _BottomTabItem(
                        tab: _tabs[i],
                        selected: i == safeIndex,
                        onTap: () => context.go(_tabs[i].location),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomTabItem extends StatelessWidget {
  const _BottomTabItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _ShellTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = const Color(0xFFE96DA0);
    final inactiveColor = const Color(0xFF8A6A1D);

    return InkWell(
      borderRadius: BorderRadius.circular(40),
      onTap: onTap,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: selected ? 84 : 76,
          height: 66,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(34),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                tab.icon,
                color: selected ? Colors.white : inactiveColor,
                size: 23,
              ),
              const SizedBox(height: 4),
              Text(
                tab.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellTab {
  const _ShellTab({
    required this.label,
    required this.icon,
    required this.location,
  });

  final String label;
  final IconData icon;
  final String location;
}
