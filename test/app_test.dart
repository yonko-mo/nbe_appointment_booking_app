import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nbe_appointment_booking_app/app.dart';

import 'helpers/fake_booking_repo.dart';

void main() {
  testWidgets('starts in Arabic, right to left, with Western digits', (
    tester,
  ) async {
    // What main() does once Firebase is ready.
    runNbeApp(FakeBookingRepo());
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(Scaffold));
    expect(Localizations.localeOf(context), const Locale('ar'));
    expect(Directionality.of(context), TextDirection.rtl);

    final localizations = MaterialLocalizations.of(context);
    final date = DateTime(2026, 12, 15);
    expect(localizations.formatDecimal(15), '15');
    expect(localizations.formatFullDate(date), contains('15 ديسمبر 2026'));
    expect(localizations.formatMonthYear(date), contains('2026'));
  });

  testWidgets('the logo asset is bundled', (tester) async {
    final data = await tester.runAsync(
      () => rootBundle.load('assets/images/nbe_logo.png'),
    );
    expect(data!.lengthInBytes, greaterThan(0));
  });
}
