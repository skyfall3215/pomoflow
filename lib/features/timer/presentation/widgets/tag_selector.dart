import 'package:flutter/material.dart';
import '../../../../core/theme/pomoflow_tokens.dart';
import '../../../../data/db/app_database.dart';
import '../../../../l10n/app_localizations.dart';

class TagSelector extends StatelessWidget {
  const TagSelector({
    super.key,
    required this.tags,
    required this.selectedTagId,
    required this.onSelected,
    this.onManageTags,
  });

  final List<Tag> tags;
  final String? selectedTagId;
  final ValueChanged<String?> onSelected;
  final VoidCallback? onManageTags;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _TagPill(
          label: l10n.tagNone,
          selected: selectedTagId == null,
          onTap: () => onSelected(null),
        ),
        for (final tag in tags)
          _TagPill(
            label: tag.name,
            selected: selectedTagId == tag.id,
            onTap: () => onSelected(tag.id),
          ),
        if (onManageTags != null)
          InkWell(
            key: const Key('manage_tags_button'),
            onTap: onManageTags,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: tokens.border, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 14, color: tokens.muted),
                  const SizedBox(width: 4),
                  Text(
                    l10n.tagManageAction,
                    style: TextStyle(
                      fontSize: 12,
                      color: tokens.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? tokens.surface2 : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? tokens.text : tokens.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? tokens.text : tokens.muted,
          ),
        ),
      ),
    );
  }
}
