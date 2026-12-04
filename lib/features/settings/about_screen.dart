import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_info.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/packs/pack_models.dart';
import '../../shared/widgets/widgets.dart';
import '../library/library_state.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final registry = ref.watch(packRegistryProvider);
    final installedPacks =
        registry?.listAll(onlyEnabled: false) ?? const <InstalledPack>[];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(AppInfo.appName, style: typography.displaySerif),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    TagPill(label: 'v${AppInfo.appVersion}'),
                    const TagPill(label: AppInfo.applicationId),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.aboutPrivacySummary,
                  style: typography.uiBody.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.aboutSourcesTitle, style: typography.titleSerif),
                const SizedBox(height: 10),
                if (installedPacks.isEmpty)
                  Text(
                    l10n.aboutNoPacksInstalled,
                    style: typography.uiBody.copyWith(color: colors.textMuted),
                  )
                else
                  for (var i = 0; i < installedPacks.length; i++) ...<Widget>[
                    if (i > 0) Divider(color: colors.border, height: 18),
                    _PackLicenseTile(pack: installedPacks[i]),
                  ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: AppInfo.appName,
                applicationVersion: AppInfo.appVersion,
              );
            },
            child: Row(
              children: <Widget>[
                Icon(Icons.gavel_rounded, color: colors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.aboutOpenSourceLicenses,
                        style: typography.uiBody.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.aboutOpenSourceLicensesSubtitle,
                        style: typography.uiLabel,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.textMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PackLicenseTile extends StatelessWidget {
  const _PackLicenseTile({required this.pack});

  final InstalledPack pack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                pack.title,
                style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            TagPill(label: 'v${pack.version}'),
          ],
        ),
        const SizedBox(height: 4),
        if (pack.author != null && pack.author!.isNotEmpty)
          Text(
            pack.author!,
            style: typography.uiLabel.copyWith(color: colors.textMuted),
          ),
        const SizedBox(height: 4),
        Text(
          '${l10n.aboutLicenseLabel}: ${pack.license}',
          style: typography.uiLabel,
        ),
        const SizedBox(height: 2),
        Text(
          '${l10n.referenceSourceLabel}: ${pack.source}',
          style: typography.uiLabel.copyWith(color: colors.textMuted),
        ),
      ],
    );
  }
}
