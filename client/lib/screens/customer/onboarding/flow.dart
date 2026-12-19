import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../widgets/brand.dart';

/// Which onboarding steps apply, so each screen can show "Step x of y".
/// New customers register first; business applicants also give business details.
class FlowSteps {
  const FlowSteps(this.steps);

  final List<String> steps;

  static const newCustomer = FlowSteps([
    'registration',
    'business',
    'finance',
    'cibil',
    'abb',
    'readiness',
    'documents',
  ]);
  static const returning = FlowSteps([
    'business',
    'finance',
    'cibil',
    'abb',
    'readiness',
    'documents',
  ]);

  /// Drops the business-details step for individual / professional applicants.
  FlowSteps forApplicant({required bool isBusiness}) => isBusiness
      ? this
      : FlowSteps([
          for (final s in steps)
            if (s != 'business') s,
        ]);

  Widget header(BuildContext context, String step) {
    final i = steps.indexOf(step) + 1;
    return StepHeader(
      step: i,
      total: steps.length,
      label: AppLocalizations.of(context).stepOf(i, steps.length),
    );
  }
}
