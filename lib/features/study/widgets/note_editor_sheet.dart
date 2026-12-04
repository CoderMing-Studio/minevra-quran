import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/user_db/study_repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../study_state.dart';
import 'simple_markdown_view.dart';

/// Markdown note editor with live Edit / Preview toggle.
/// Can be linked to an ayah range or an optional tafsir block.
class NoteEditorSheet extends ConsumerStatefulWidget {
  const NoteEditorSheet({
    super.key,
    required this.sura,
    required this.startAyah,
    this.endAyah,
    this.existingNote,
    this.sourcePackId,
    this.tafsirBlockId,
  });

  final int sura;
  final int startAyah;
  final int? endAyah;
  final StudyNote? existingNote;
  final String? sourcePackId;
  final int? tafsirBlockId;

  @override
  ConsumerState<NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends ConsumerState<NoteEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  bool _previewMode = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existingNote?.title ?? '');
    _bodyController =
        TextEditingController(text: widget.existingNote?.bodyMd ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _save() {
    final body = _bodyController.text.trim();
    if (body.isEmpty) return;
    ref.read(studyProvider.notifier).saveNote(
          id: widget.existingNote?.id,
          sura: widget.sura,
          startAyah: widget.startAyah,
          endAyah: widget.endAyah ?? widget.existingNote?.endAyah,
          title: _titleController.text,
          bodyMd: body,
          sourcePackId:
              widget.sourcePackId ?? widget.existingNote?.sourcePackId,
          tafsirBlockId:
              widget.tafsirBlockId ?? widget.existingNote?.tafsirBlockId,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  FilterCountChip(
                    label: l10n.studyNoteEditTab,
                    selected: !_previewMode,
                    onTap: () => setState(() => _previewMode = false),
                  ),
                  const SizedBox(width: 8),
                  FilterCountChip(
                    label: l10n.studyNotePreviewTab,
                    selected: _previewMode,
                    onTap: () => setState(() => _previewMode = true),
                  ),
                  const Spacer(),
                  if (widget.existingNote != null)
                    IconButton(
                      tooltip: l10n.libraryDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.accent,
                      ),
                      onPressed: () {
                        ref
                            .read(studyProvider.notifier)
                            .deleteNote(widget.existingNote!.id);
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (!_previewMode) ...<Widget>[
                TextField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.studyNoteTitleHint,
                    hintStyle: typography.uiLabel,
                    filled: true,
                    fillColor: colors.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius - 8),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius - 8),
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _bodyController,
                  minLines: 5,
                  maxLines: 10,
                  decoration: InputDecoration(
                    hintText: l10n.studyNoteBodyHint,
                    hintStyle: typography.uiLabel,
                    filled: true,
                    fillColor: colors.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius - 8),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius - 8),
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                ),
              ] else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius - 6),
                    border: Border.all(color: colors.border),
                  ),
                  child: SimpleMarkdownView(
                    markdown: _bodyController.text.trim().isEmpty
                        ? l10n.studyNotePreviewEmpty
                        : _bodyController.text,
                  ),
                ),
              const SizedBox(height: 14),
              PrimaryPillButton(
                label: l10n.studySave,
                icon: Icons.check_rounded,
                expanded: true,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
