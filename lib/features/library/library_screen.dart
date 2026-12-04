import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../shared/widgets/widgets.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navLibrary)),
      body: EmptyStateView(
        title: l10n.navLibrary,
        message: l10n.placeholderSubtitle,
        icon: Icons.collections_bookmark_outlined,
      ),
    );
  }
}
