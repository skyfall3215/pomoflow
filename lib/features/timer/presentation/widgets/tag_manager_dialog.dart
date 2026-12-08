import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/pomoflow_tokens.dart';
import '../../../../data/db/app_database.dart';
import '../../../../data/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/timer_controller.dart';

Future<void> showTagManagerDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const TagManagerDialog(),
  );
}

class TagManagerDialog extends ConsumerStatefulWidget {
  const TagManagerDialog({super.key});

  @override
  ConsumerState<TagManagerDialog> createState() => _TagManagerDialogState();
}

class _TagManagerDialogState extends ConsumerState<TagManagerDialog> {
  final _newTagController = TextEditingController();
  final _editController = TextEditingController();
  String? _editingTagId;

  @override
  void dispose() {
    _newTagController.dispose();
    _editController.dispose();
    super.dispose();
  }

  Future<void> _addTag(List<Tag> currentTags) async {
    final name = _newTagController.text.trim();
    if (name.isEmpty) return;
    await ref.read(appDatabaseProvider).upsertTag(
          id: const Uuid().v4(),
          name: name,
          sortOrder: currentTags.length,
          updatedAtMs: ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
        );
    _newTagController.clear();
    ref.read(syncControllerProvider.notifier).scheduleSync();
  }

  void _startEditing(Tag tag) {
    setState(() {
      _editingTagId = tag.id;
      _editController.text = tag.name;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingTagId = null;
      _editController.clear();
    });
  }

  Future<void> _saveEditing(Tag tag) async {
    final trimmed = _editController.text.trim();
    if (trimmed.isEmpty) {
      _cancelEditing();
      return;
    }
    await ref.read(appDatabaseProvider).upsertTag(
          id: tag.id,
          name: trimmed,
          sortOrder: tag.sortOrder,
          updatedAtMs: ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
        );
    ref.read(syncControllerProvider.notifier).scheduleSync();
    if (mounted) {
      _cancelEditing();
    }
  }

  Future<void> _deleteTag(BuildContext context, Tag tag) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tagDeleteConfirmTitle),
        content: Text(l10n.tagDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.danger,
              foregroundColor: tokens.onColor(tokens.danger),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (_editingTagId == tag.id && mounted) {
        _cancelEditing();
      }
      await ref.read(appDatabaseProvider).softDeleteTag(
            tag.id,
            ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
          );
      if (ref.read(settingsProvider).selectedTagId == tag.id) {
        await ref.read(settingsProvider.notifier).setSelectedTagId(null);
      }
      if (ref.read(timerControllerProvider).tagId == tag.id) {
        ref.read(timerControllerProvider.notifier).setTagId(null);
      }
      ref.read(syncControllerProvider.notifier).scheduleSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final tags = ref.watch(activeTagsProvider).valueOrNull ?? const <Tag>[];

    return AlertDialog(
      title: Text(l10n.tagManageTitle),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('tag_manager_input'),
                    controller: _newTagController,
                    onSubmitted: (_) => unawaited(_addTag(tags)),
                    decoration: InputDecoration(
                      hintText: l10n.tagAddHint,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  key: const Key('tag_manager_add_button'),
                  onPressed: () => unawaited(_addTag(tags)),
                  child: Text(l10n.actionAdd),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (tags.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  l10n.tagEmptyHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: tokens.muted),
                ),
              )
            else
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                decoration: BoxDecoration(
                  color: tokens.bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tokens.border, width: 1),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: tags.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: tokens.border),
                  itemBuilder: (ctx, index) {
                    final tag = tags[index];
                    final isEditing = _editingTagId == tag.id;

                    if (isEditing) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: Key('tag_edit_input_${tag.id}'),
                                controller: _editController,
                                autofocus: true,
                                onSubmitted: (_) =>
                                    unawaited(_saveEditing(tag)),
                                decoration: InputDecoration(
                                  hintText: l10n.tagRenameHint,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              key: Key('tag_edit_save_${tag.id}'),
                              tooltip: l10n.actionSave,
                              iconSize: 18,
                              visualDensity: VisualDensity.compact,
                              color: tokens.breakAccent,
                              onPressed: () => unawaited(_saveEditing(tag)),
                              icon: const Icon(Icons.check),
                            ),
                            IconButton(
                              key: Key('tag_edit_cancel_${tag.id}'),
                              tooltip: l10n.actionCancel,
                              iconSize: 18,
                              visualDensity: VisualDensity.compact,
                              color: tokens.muted,
                              onPressed: _cancelEditing,
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              tag.name,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          IconButton(
                            key: Key('tag_edit_${tag.id}'),
                            tooltip: l10n.actionEdit,
                            iconSize: 18,
                            visualDensity: VisualDensity.compact,
                            color: tokens.muted,
                            onPressed: () => _startEditing(tag),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            key: Key('tag_delete_${tag.id}'),
                            tooltip: l10n.actionDelete,
                            iconSize: 18,
                            visualDensity: VisualDensity.compact,
                            color: tokens.danger,
                            onPressed: () =>
                                unawaited(_deleteTag(context, tag)),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionDone),
        ),
      ],
    );
  }
}
