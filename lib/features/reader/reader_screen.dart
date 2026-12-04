import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../shared/widgets/widgets.dart';

class ReaderScreen extends StatelessWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navQuran)),
      body: EmptyStateView(
        title: l10n.navQuran,
        message: l10n.placeholderSubtitle,
        icon: Icons.auto_stories_outlined,
      ),
    );
  }
}
