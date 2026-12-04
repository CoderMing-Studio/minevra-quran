import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/reader/reader_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// 5-tab persistent bottom navigation shell (Bugün · Kur'an · Ara · Kütüphane · Ben).
/// Hides the bottom bar while Focus (Zen) mode is active on the Quran tab.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onTap(WidgetRef ref, int index) {
    HapticFeedback.selectionClick();
    if (index != 1 && ref.read(readerProvider).isZenMode) {
      ref.read(readerProvider.notifier).toggleZenMode(false);
    }
    ref.read(readerProvider.notifier).syncKeepScreenOn(
          isReaderVisible: index == 1,
        );
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final isZenMode = ref.watch(
      readerProvider.select((ReaderState s) => s.isZenMode),
    );
    final hideBottomBar = isZenMode && navigationShell.currentIndex == 1;

    final items = <_NavTabItem>[
      _NavTabItem(
        label: l10n.navToday,
        icon: Icons.wb_sunny_outlined,
        activeIcon: Icons.wb_sunny_rounded,
      ),
      _NavTabItem(
        label: l10n.navQuran,
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
      ),
      _NavTabItem(
        label: l10n.navSearch,
        icon: Icons.search_outlined,
        activeIcon: Icons.search_rounded,
      ),
      _NavTabItem(
        label: l10n.navLibrary,
        icon: Icons.collections_bookmark_outlined,
        activeIcon: Icons.collections_bookmark_rounded,
      ),
      _NavTabItem(
        label: l10n.navMe,
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: hideBottomBar
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.border, width: 1)),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 62,
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < items.length; i++)
                        Expanded(
                          child: _NavButton(
                            item: items[i],
                            selected: navigationShell.currentIndex == i,
                            accentColor: colors.accent,
                            mutedColor: colors.textMuted,
                            labelStyle: typography.uiLabel,
                            onTap: () => _onTap(ref, i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _NavTabItem {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.accentColor,
    required this.mutedColor,
    required this.labelStyle,
    required this.onTap,
  });

  final _NavTabItem item;
  final bool selected;
  final Color accentColor;
  final Color mutedColor;
  final TextStyle labelStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? accentColor : mutedColor;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(selected ? item.activeIcon : item.icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle.copyWith(
              fontSize: 11,
              color: color,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
