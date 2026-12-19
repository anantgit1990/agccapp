import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/case.dart';
import '../theme.dart';

const _groupIcons = {
  'business': Icons.business_center_outlined,
  'personal': Icons.person_outline,
  'other': Icons.tune,
};

/// The grouped requirement picker shared by the customer, agent and staff lead flows
/// ("What are you looking for?" / "What is Client Looking For?").
///
/// Each group (Product, Personal Finance, Other Requirements) is a card that is
/// collapsed by default and expands on tap. The group holding the current selection
/// starts expanded, so an already-chosen value stays visible.
class RequirementSelector extends StatelessWidget {
  const RequirementSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: onChanged,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: group, value: items)
              in requirementGroups.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  // Open the group that holds the current selection; otherwise collapsed.
                  initiallyExpanded: items.contains(selected),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  tilePadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                  childrenPadding: const EdgeInsets.only(bottom: 6),
                  leading: Icon(_groupIcons[group], color: AppColors.gold),
                  title: Text(
                    l.requirementGroup(group),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  children: [
                    for (final code in items)
                      RadioListTile<String>(
                        value: code,
                        contentPadding: const EdgeInsets.only(
                          left: 22,
                          right: 4,
                        ),
                        dense: true,
                        title: Text(
                          l.requirement(code),
                          style: const TextStyle(fontSize: 15),
                        ),
                        secondary: Icon(
                          requirementIcon(code),
                          size: 20,
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
