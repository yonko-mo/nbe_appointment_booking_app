import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/app_locale.dart';
import 'core/theme/app_theme.dart';
import 'features/booking/domain/booking_schedule.dart';
import 'features/booking/domain/repos/booking_repo.dart';
import 'features/booking/presentation/ui/booking_page.dart';

/// Starts the app over [bookingRepo]. Tests pass a fake one.
void runNbeApp(BookingRepo bookingRepo, {BookingSchedule? schedule}) {
  AppLocale.useWesternDigits();
  LicenseRegistry.addLicense(_fontLicense);
  runApp(NbeApp(bookingRepo: bookingRepo, schedule: schedule));
}

/// The bundled font's license, listed with the packages' licenses.
Stream<LicenseEntry> _fontLicense() async* {
  final text = await rootBundle.loadString(
    'assets/fonts/ibm_plex_sans_arabic/OFL.txt',
  );
  yield LicenseEntryWithLineBreaks(const ['IBM Plex Sans Arabic'], text);
}

class NbeApp extends StatelessWidget {
  const NbeApp({super.key, required this.bookingRepo, this.schedule});

  final BookingRepo bookingRepo;

  /// Defaults to the real clock.
  final BookingSchedule? schedule;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'حجز المواعيد',
      theme: AppTheme.light,
      // The Arabic locale makes the whole app right-to-left.
      locale: AppLocale.arabic,
      supportedLocales: const [AppLocale.arabic],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: BookingPage(repo: bookingRepo, schedule: schedule),
    );
  }
}
