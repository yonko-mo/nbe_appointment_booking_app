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

  static const String _label = 'اختر الفرع';

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    // The design words and colors the placeholder differently on error.
    final placeholder = hasError ? 'اختر فرع البنك الأهلي المصري' : _label;

    return FieldShell(
      label: _label,
      error: error,
      locked: locked,
      child: BookingDropdown<Branch>(
        icon: Icons.account_balance_outlined,
        value: selected,
        placeholder: placeholder,
        readPlaceholder: placeholder != _label,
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
