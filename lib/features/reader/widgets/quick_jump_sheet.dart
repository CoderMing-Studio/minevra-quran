import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../reader_state.dart';

enum _JumpTab {
  sura,
  juz,
  hizb,
  page,
}

/// Quick navigation bottom sheet: Sura (Mushaf / Revelation order), Ayah jump,
/// Juz, Hizb, and Page.
class QuickJumpSheet extends StatefulWidget {
  const QuickJumpSheet({
    super.key,
    required this.state,
    required this.pageSummaries,
    required this.juzStarts,
    required this.hizbStarts,
    required this.onJumpToAyah,
    required this.onJumpToPage,
  });

  final ReaderState state;
  final List<PageSummary> pageSummaries;
  final List<JuzStart> juzStarts;
  final List<HizbStart> hizbStarts;
  final void Function(int sura, int ayah) onJumpToAyah;
  final ValueChanged<int> onJumpToPage;

  @override
  State<QuickJumpSheet> createState() => _QuickJumpSheetState();
}

class _QuickJumpSheetState extends State<QuickJumpSheet> {
  _JumpTab _tab = _JumpTab.sura;
  SuraSortOrder _sortOrder = SuraSortOrder.mushaf;
  final TextEditingController _queryController = TextEditingController();
  final TextEditingController _ayahInputController = TextEditingController();

  @override
  void dispose() {
    _queryController.dispose();
    _ayahInputController.dispose();
    super.dispose();
  }

  void _handleDirectAyahJump() {
    final raw = _ayahInputController.text.trim();
    if (raw.isEmpty) return;
    if (raw.contains(':')) {
      final parts = raw.split(':');
      final s = int.tryParse(parts[0].trim());
      final a = parts.length > 1 ? int.tryParse(parts[1].trim()) : 1;
      if (s != null && a != null && s > 0 && a > 0) {
        widget.onJumpToAyah(s, a);
        Navigator.of(context).pop();
      }
      return;
    }
    final ayahNum = int.tryParse(raw);
    if (ayahNum != null && ayahNum > 0) {
      widget.onJumpToAyah(widget.state.currentSura, ayahNum);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final langCode = Localizations.localeOf(context).languageCode;

    final maxHeight = MediaQuery.of(context).size.height * 0.72;

    return SizedBox(
      height: maxHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                FilterCountChip(
                  label: l10n.readerJumpSura,
                  count: widget.state.suras.length,
                  selected: _tab == _JumpTab.sura,
                  onTap: () => setState(() => _tab = _JumpTab.sura),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.readerJuzLabel,
                  count: widget.juzStarts.length,
                  selected: _tab == _JumpTab.juz,
                  onTap: () => setState(() => _tab = _JumpTab.juz),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.readerHizbLabel,
                  count: widget.hizbStarts.length,
                  selected: _tab == _JumpTab.hizb,
                  onTap: () => setState(() => _tab = _JumpTab.hizb),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.readerPageLabel,
                  count: widget.pageSummaries.length,
                  selected: _tab == _JumpTab.page,
                  onTap: () => setState(() => _tab = _JumpTab.page),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _ayahInputController,
                  keyboardType: TextInputType.text,
                  onSubmitted: (_) => _handleDirectAyahJump(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.readerJumpAyahHint,
                    hintStyle: typography.uiLabel,
                    filled: true,
                    fillColor: colors.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PrimaryPillButton(
                label: l10n.readerJumpGo,
                onPressed: _handleDirectAyahJump,
              ),
            ],
          ),
          if (_tab == _JumpTab.sura) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                FilterCountChip(
                  label: l10n.readerSortMushaf,
                  selected: _sortOrder == SuraSortOrder.mushaf,
                  onTap: () => setState(() => _sortOrder = SuraSortOrder.mushaf),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.readerSortRevelation,
                  selected: _sortOrder == SuraSortOrder.revelation,
                  onTap: () =>
                      setState(() => _sortOrder = SuraSortOrder.revelation),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _queryController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: colors.textMuted,
                ),
                hintText: l10n.readerSearchSuraHint,
                hintStyle: typography.uiLabel,
                filled: true,
                fillColor: colors.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                  borderSide: BorderSide(color: colors.border),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: switch (_tab) {
              _JumpTab.sura => _buildSuraList(langCode, l10n),
              _JumpTab.juz => _buildJuzList(l10n),
              _JumpTab.hizb => _buildHizbList(l10n),
              _JumpTab.page => _buildPageList(l10n),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSuraList(String langCode, AppLocalizations l10n) {
    final colors = context.colors;
    final typography = context.typography;
    final query = _queryController.text.trim().toLowerCase();

    final list = List<SuraInfo>.from(widget.state.suras);
    if (_sortOrder == SuraSortOrder.revelation) {
      list.sort(
        (SuraInfo a, SuraInfo b) =>
            a.revelationOrder.compareTo(b.revelationOrder),
      );
    } else {
      list.sort((SuraInfo a, SuraInfo b) => a.sura.compareTo(b.sura));
    }

    final filtered = query.isEmpty
        ? list
        : list.where((SuraInfo s) {
            return '${s.sura}'.contains(query) ||
                s.nameTr.toLowerCase().contains(query) ||
                s.nameEn.toLowerCase().contains(query) ||
                s.nameTranslit.toLowerCase().contains(query) ||
                s.nameAr.contains(query);
          }).toList(growable: false);

    return ListView.separated(
      itemCount: filtered.length,
      separatorBuilder: (_, __) => Divider(color: colors.border, height: 1),
      itemBuilder: (BuildContext context, int index) {
        final sura = filtered[index];
        final isCurrent = sura.sura == widget.state.currentSura;
        final place = sura.revelationPlace.toLowerCase() == 'medinan'
            ? l10n.readerMedinan
            : l10n.readerMeccan;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: CircleAvatar(
            radius: 16,
            backgroundColor: isCurrent ? colors.accent : colors.surfaceAlt,
            child: Text(
              '${sura.sura}',
              style: typography.tagMono.copyWith(
                color: isCurrent ? Colors.white : colors.text,
              ),
            ),
          ),
          title: Text(
            sura.localizedName(langCode),
            style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '$place · ${sura.ayahCount} ${l10n.readerAyahUnit} · #${sura.revelationOrder}',
            style: typography.uiLabel,
          ),
          trailing: Text(
            sura.nameAr,
            textDirection: TextDirection.rtl,
            style: typography.arabicAlt.copyWith(fontSize: 18),
          ),
          onTap: () {
            widget.onJumpToAyah(sura.sura, 1);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  Widget _buildJuzList(AppLocalizations l10n) {
    final colors = context.colors;
    final typography = context.typography;
    return ListView.separated(
      itemCount: widget.juzStarts.length,
      separatorBuilder: (_, __) => Divider(color: colors.border, height: 1),
      itemBuilder: (BuildContext context, int index) {
        final item = widget.juzStarts[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(
            '${l10n.readerJuzLabel} ${item.juz}',
            style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${item.sura}:${item.ayah} · ${l10n.readerPageShort} ${item.page}',
            style: typography.uiLabel,
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: colors.textMuted),
          onTap: () {
            widget.onJumpToAyah(item.sura, item.ayah);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  Widget _buildHizbList(AppLocalizations l10n) {
    final colors = context.colors;
    final typography = context.typography;
    return ListView.separated(
      itemCount: widget.hizbStarts.length,
      separatorBuilder: (_, __) => Divider(color: colors.border, height: 1),
      itemBuilder: (BuildContext context, int index) {
        final item = widget.hizbStarts[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(
            '${l10n.readerHizbLabel} ${item.hizbNumber} (${item.quarterIndex + 1}/4)',
            style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${item.sura}:${item.ayah} · ${l10n.readerPageShort} ${item.page}',
            style: typography.uiLabel,
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: colors.textMuted),
          onTap: () {
            widget.onJumpToAyah(item.sura, item.ayah);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  Widget _buildPageList(AppLocalizations l10n) {
    final colors = context.colors;
    final typography = context.typography;
    return ListView.separated(
      itemCount: widget.pageSummaries.length,
      separatorBuilder: (_, __) => Divider(color: colors.border, height: 1),
      itemBuilder: (BuildContext context, int index) {
        final item = widget.pageSummaries[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(
            '${l10n.readerPageLabel} ${item.page}',
            style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${item.firstSura}:${item.firstAyah} · ${l10n.readerJuzLabel} ${item.juz}',
            style: typography.uiLabel,
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: colors.textMuted),
          onTap: () {
            widget.onJumpToPage(item.page);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }
}
