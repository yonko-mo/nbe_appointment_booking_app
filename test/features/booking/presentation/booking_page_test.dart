import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nbe_appointment_booking_app/app.dart';
import 'package:nbe_appointment_booking_app/core/errors/booking_exception.dart';
import 'package:nbe_appointment_booking_app/core/localization/app_locale.dart';
import 'package:nbe_appointment_booking_app/features/booking/data/static_branches.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/booking_schedule.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/models/booking_details.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/widgets/branch_field.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/widgets/date_field.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/widgets/time_field.dart';

import '../../../helpers/fake_booking_repo.dart';

// Sunday 13 December 2026, so Monday the 14th is the first bookable date.
final _schedule = BookingSchedule(clock: () => DateTime.utc(2026, 12, 13, 10));

const _id = '29501011234567';
const _submit = 'تأكيد الحجز';
const _loadingSlots = 'جاري تحميل المواعيد...';
const _success = 'تم حجز موعدك بنجاح';
const _failureTitle = 'تعذر إتمام الحجز';
const _monday = 'الاثنين، 14 ديسمبر 2026';

Future<FakeBookingRepo> _start(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeBookingRepo();
  await tester.pumpWidget(NbeApp(bookingRepo: repo, schedule: _schedule));
  await tester.pumpAndSettle();
  return repo;
}

/// Pumps without settling: progress indicators never stop.
Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await _pump(tester);
  await tester.tap(finder);
  await _pump(tester);
}

Future<void> _chooseBranch(WidgetTester tester, int index) async {
  await _tap(tester, find.byType(BranchField));
  await tester.tap(find.text(staticBranches[index].name).last);
  await _pump(tester);
}

Future<void> _chooseFirstDate(WidgetTester tester) async {
  await _tap(tester, find.byType(DateField));
  final localizations = MaterialLocalizations.of(
    tester.element(find.byType(DatePickerDialog)),
  );
  await tester.tap(find.text(localizations.okButtonLabel));
  await _pump(tester);
}

Future<void> _chooseTime(WidgetTester tester, String label) async {
  await _tap(tester, find.byType(TimeField));
  await tester.tap(find.text(label).last);
  await _pump(tester);
}

/// Fills the form, with the slots loaded and none taken.
Future<void> _fill(WidgetTester tester, FakeBookingRepo repo) async {
  await tester.enterText(find.byType(TextField), _id);
  await _chooseBranch(tester, 0);
  await _chooseFirstDate(tester);
  repo.sendSlots({});
  await _pump(tester);
  await _chooseTime(tester, '10 صباحًا');
}

String _typedId(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  setUp(AppLocale.useWesternDigits);

  testWidgets('loads the slots of the chosen branch and date', (tester) async {
    final repo = await _start(tester);
    await _chooseBranch(tester, 0);
    expect(repo.watched, isEmpty);

    await _chooseFirstDate(tester);
    expect(repo.watched, [(staticBranches[0].id, DateTime(2026, 12, 14))]);
    expect(find.text(_loadingSlots), findsOneWidget);
    // Nothing can be chosen until they arrive.
    await _tap(tester, find.byType(TimeField));
    expect(find.text('9 صباحًا'), findsNothing);

    repo.sendSlots({'09:00'});
    await _pump(tester);
    expect(find.text(_loadingSlots), findsNothing);
    expect(find.text('اختر الموعد'), findsOneWidget);

    await _chooseBranch(tester, 1);
    expect(repo.watched.last, (staticBranches[1].id, DateTime(2026, 12, 14)));
    expect(find.text(_loadingSlots), findsOneWidget);
  });

  testWidgets('reports slots that never arrive, and recovers', (tester) async {
    final repo = await _start(tester);
    await _chooseBranch(tester, 0);
    await _chooseFirstDate(tester);

    await tester.pump(const Duration(seconds: 10));
    expect(find.text(BookingFailure.noConnection.message), findsOneWidget);
    expect(find.text(_loadingSlots), findsNothing);

    repo.sendSlots({});
    await _pump(tester);
    expect(find.text(BookingFailure.noConnection.message), findsNothing);
    await _chooseTime(tester, '10 صباحًا');
    expect(find.text('10 صباحًا'), findsOneWidget);
  });

  testWidgets('confirming again retries slots that failed', (tester) async {
    final repo = await _start(tester);
    await _chooseBranch(tester, 0);
    await _chooseFirstDate(tester);
    repo.failSlots(BookingFailure.unknown);
    await _pump(tester);
    expect(find.text(BookingFailure.unknown.message), findsOneWidget);

    await _tap(tester, find.text(_submit));
    expect(repo.watched, hasLength(2));
    expect(find.text(_loadingSlots), findsOneWidget);
    repo.sendSlots({});
    await _pump(tester);
  });

  testWidgets('shows success, then empties the form', (tester) async {
    final repo = await _start(tester);
    await _fill(tester, repo);
    await _tap(tester, find.text(_submit));

    expect(repo.booked.single.nationalId, _id);
    expect(repo.booked.single.time, '10:00');
    expect(find.text('جاري تأكيد الحجز...'), findsOneWidget);
    expect(find.text(_success), findsNothing);
    // The live list may show our own slot as taken before the save returns.
    repo.sendSlots({'10:00'});
    await _pump(tester);
    expect(find.text('10 صباحًا'), findsOneWidget);
    expect(_typedId(tester), _id);

    repo.succeed();
    await tester.pumpAndSettle();
    expect(find.text(_success), findsOneWidget);
    // Nothing is cleared while the confirmation is showing, and our own slot
    // showing as taken is not reported as a problem.
    expect(_typedId(tester), _id);
    expect(find.text(_failureTitle), findsNothing);
    repo.sendSlots({'10:00', '11:00'});
    await tester.pumpAndSettle();
    expect(find.text(_failureTitle), findsNothing);

    await tester.tap(find.text('حسناً'));
    await tester.pumpAndSettle();
    expect(find.text(_success), findsNothing);
    expect(_typedId(tester), isEmpty);
    expect(find.text(_monday), findsNothing);
    // An untouched branch field shows its label and placeholder, both alike.
    expect(find.text('اختر الفرع'), findsNWidgets(2));
    expect(find.text('اختر الفرع والتاريخ أولاً'), findsOneWidget);
    expect(find.text(_failureTitle), findsNothing);
    expect(repo.isWatched, isFalse);
  });

  testWidgets('keeps the form and names a slot just taken', (tester) async {
    final repo = await _start(tester);
    await _fill(tester, repo);
    await _tap(tester, find.text(_submit));

    repo.sendSlots({'10:00'});
    repo.fail(const BookingException(BookingFailure.slotTaken));
    await tester.pumpAndSettle();

    expect(find.text(BookingFailure.slotTaken.message), findsOneWidget);
    // The server's reason wins over the general hint about the fields.
    expect(find.textContaining('يرجى تصحيح الحقول'), findsNothing);
    expect(find.text('يرجى اختيار الموعد المتاح'), findsOneWidget);
    expect(find.text('10 صباحًا'), findsNothing);
    expect(find.text(_success), findsNothing);
    expect(_typedId(tester), _id);
    expect(find.text(_monday), findsOneWidget);

    await _chooseTime(tester, '10:15 صباحًا');
    expect(find.text(BookingFailure.slotTaken.message), findsNothing);
  });

  testWidgets('an earlier booking that turns out saved is shown', (
    tester,
  ) async {
    final repo = await _start(tester);
    await _fill(tester, repo);
    await _tap(tester, find.text(_submit));

    final earlier = BookingDetails(
      nationalId: _id,
      branch: staticBranches[3],
      date: DateTime(2026, 12, 14),
      time: '13:00',
    );
    repo.succeed(earlier);
    await tester.pumpAndSettle();

    expect(find.text(_success), findsOneWidget);
    expect(find.text(staticBranches[3].name), findsWidgets);
    expect(find.text('1 ظهرًا'), findsOneWidget);
  });

  testWidgets('a lost connection has its own message', (tester) async {
    final repo = await _start(tester);
    await _fill(tester, repo);
    await _tap(tester, find.text(_submit));

    repo.fail(const BookingException(BookingFailure.noConnection));
    await tester.pumpAndSettle();

    expect(find.text(BookingFailure.noConnection.message), findsOneWidget);
    expect(find.text(BookingFailure.refused.message), findsNothing);
    expect(find.text('10 صباحًا'), findsOneWidget);
  });

  testWidgets('shows a safe message for an unexplained refusal', (
    tester,
  ) async {
    final repo = await _start(tester);
    await _fill(tester, repo);
    await _tap(tester, find.text(_submit));

    repo.fail(const BookingException(BookingFailure.refused));
    await tester.pumpAndSettle();

    expect(
      find.text('تعذر الحجز. قد يكون لهذا الرقم القومي حجز قادم بالفعل.'),
      findsOneWidget,
    );
    expect(find.text('10 صباحًا'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '29501011234560');
    await _pump(tester);
    expect(find.text(_failureTitle), findsNothing);
  });
}
