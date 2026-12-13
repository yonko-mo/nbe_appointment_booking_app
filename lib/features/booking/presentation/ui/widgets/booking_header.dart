import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';

/// White header with the official logo, the title and the introduction.
class BookingHeader extends StatelessWidget {
  const BookingHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Image.asset(
                'assets/images/nbe_logo.png',
                height: 44,
                semanticLabel: 'البنك الأهلي المصري',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'حجز موعد',
              style: textTheme.headlineLarge?.copyWith(color: AppColors.text),
            ),
            const SizedBox(height: 4),
            Text(
              'احجز موعدك مسبقاً لزيارة أحد فروع البنك الأهلي المصري '
              'لتقليل وقت الانتظار وإتمام معاملاتك بسهولة.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
