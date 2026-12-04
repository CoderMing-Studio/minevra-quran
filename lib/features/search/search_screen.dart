import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../shared/widgets/widgets.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSearch)),
      body: EmptyStateView(
        title: l10n.navSearch,
        message: l10n.placeholderSubtitle,
        icon: Icons.search_rounded,
      ),
    );
  }
}
