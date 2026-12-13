import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../domain/models/branch.dart';
import 'booking_dropdown.dart';
import 'field_shell.dart';

class BranchField extends StatelessWidget {
  const BranchField({
    super.key,
    required this.branches,
    required this.selected,
    required this.onChanged,
    required this.error,
    required this.locked,
  });

  final List<Branch> branches;
  final Branch? selected;
  final ValueChanged<Branch?> onChanged;
  final String? error;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;

    return FieldShell(
      label: 'اختر الفرع',
      error: error,
      locked: locked,
      child: BookingDropdown<Branch>(
        icon: Icons.account_balance_outlined,
        value: selected,
        // The design words and colors the placeholder differently on error.
        placeholder: hasError ? 'اختر فرع البنك الأهلي المصري' : 'اختر الفرع',
        placeholderColor: hasError ? AppColors.textSecondary : AppColors.text,
        hasError: hasError,
        dimmed: locked,
        onChanged: locked ? null : onChanged,
        values: branches,
        labelOf: (branch) => branch.name,
      ),
    );
  }
}
