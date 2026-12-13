import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nbe_appointment_booking_app/core/localization/app_locale.dart';
import 'package:nbe_appointment_booking_app/core/theme/app_theme.dart';
import 'package:nbe_appointment_booking_app/features/booking/data/static_branches.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/booking_schedule.dart';
import 'package:nbe_appointment_booking_app/features/booking/domain/models/booking_details.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/booking_view.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/widgets/booking_success_sheet.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/widgets/branch_field.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/widgets/date_field.dart';
import 'package:nbe_appointment_booking_app/features/booking/presentation/ui/widgets/time_field.dart';

// Sunday 13 December 2026, so Monday the 14th is the first bookable date.
final _schedule = BookingSchedule(clock: () => DateTime.utc(2026, 12, 13, 10));

const _validId = '29501011234567';
const _submit = 'تأكيد الحجز';
const _idWrongLength = 'الرقم القومي غير صحيح، يجب إدخال 14 رقماً';
const _branchError = 'يرجى اختيار الفرع';
const _dateError = 'يرجى اختيار تاريخ الزيارة (من الأحد إلى الخميس)';
const _timeError = 'يرجى اختيار الموعد المتاح';
const _fullError = 'يرجى اختيار الموعد المتاح — لا توجد مواعيد متاحة حالياً';
const _failureTitle = 'تعذر إتمام الحجز';
const _monday = 'الاثنين، 14 ديسمبر 2026';
const _choosePrompt = 'اختر الموعد';

Widget _app(Widget home, {double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: AppLocale.arabic,
    supportedLocales: const [AppLocale.arabic],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  );
}

void _screen(WidgetTester tester, [Size size = const Size(390, 1400)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _chooseBranch(WidgetTester tester, int index) async {
  await _tap(tester, find.byType(BranchField));
  await tester.tap(find.text(staticBranches[index].name).last);
  await tester.pumpAndSettle();
}

/// Opens the picker, taps [day] and confirms.
Future<void> _chooseDay(WidgetTester tester, String day) async {
  await _tap(tester, find.byType(DateField));
  await tester.tap(find.text(day));
  await tester.pumpAndSettle();
  final localizations = MaterialLocalizations.of(
    tester.element(find.byType(DatePickerDialog)),
  );
  await tester.tap(find.text(localizations.okButtonLabel));
  await tester.pumpAndSettle();
}

Future<void> _openTimes(WidgetTester tester) async {
  await _tap(tester, find.byType(TimeField));
}

Future<void> _chooseTime(WidgetTester tester, String label) async {
  await _openTimes(tester);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// The screen reader node of the field that shows [label], and the lines it
/// is read as.
({SemanticsNode node, List<String> lines}) _field(
  WidgetTester tester,
  String label,
) {
  // Some labels also appear as a placeholder; both are in the same node.
  final node = tester.getSemantics(find.text(label).first);
  return (node: node, lines: node.getSemanticsData().label.split('\n'));
}

Future<void> _fillAll(WidgetTester tester, {String id = _validId}) async {
  await tester.enterText(find.byType(TextField), id);
  await _chooseBranch(tester, 0);
  await _chooseDay(tester, '14');
  await _chooseTime(tester, '10 صباحًا');
}

void main() {
  setUp(AppLocale.useWesternDigits);

  testWidgets('opens as designed, without the removed badge', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await tester.pumpAndSettle();

    expect(find.text('حجز موعد'), findsOneWidget);
    expect(find.textContaining('خدمة'), findsNothing);
    expect(find.text('أدخل 14 رقماً'), findsOneWidget);
    expect(find.text('0/14'), findsOneWidget);
    expect(find.text('يُسمح بحجز قادم واحد فقط لكل رقم قومي'), findsOneWidget);
    expect(find.text('اختر الفرع والتاريخ أولاً'), findsOneWidget);
    expect(find.text('ساعات العمل من 9 صباحًا إلى 3 عصرًا'), findsOneWidget);
    expect(find.textContaining('يرجى الحضور'), findsOneWidget);
    expect(find.text(_failureTitle), findsNothing);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled,
      isTrue,
    );
  });

  testWidgets('is right to left, with the branch arrow on the left', (
    tester,
  ) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await tester.pumpAndSettle();

    final field = find.byType(BranchField);
    final icon = tester.getCenter(
      find.descendant(
        of: field,
        matching: find.byIcon(Icons.account_balance_outlined),
      ),
    );
    final arrow = tester.getCenter(
      find.descendant(
        of: field,
        matching: find.byIcon(Icons.keyboard_arrow_down),
      ),
    );

    expect(Directionality.of(tester.element(field)), TextDirection.rtl);
    expect(arrow.dx, lessThan(icon.dx));
  });

  testWidgets('confirming an empty form shows every error', (tester) async {
    _screen(tester);
    final submitted = <BookingDetails>[];
    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          onSubmit: submitted.add,
        ),
      ),
    );
    await _tap(tester, find.text(_submit));

    expect(find.text(_failureTitle), findsOneWidget);
    expect(
      find.text('يجب إدخال الرقم القومي المكون من 14 رقماً'),
      findsOneWidget,
    );
    expect(find.text(_branchError), findsOneWidget);
    expect(find.text('اختر فرع البنك الأهلي المصري'), findsOneWidget);
    expect(find.text(_dateError), findsOneWidget);
    expect(find.text(_timeError), findsOneWidget);
    expect(find.textContaining('يرجى الحضور'), findsNothing);
    expect(submitted, isEmpty);
  });

  testWidgets('the National ID error follows what is typed', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await tester.enterText(find.byType(TextField), '2980512');
    await tester.pump();

    expect(find.text('7/14'), findsOneWidget);
    expect(find.text(_idWrongLength), findsNothing);

    await _tap(tester, find.text(_submit));
    expect(find.text(_idWrongLength), findsOneWidget);

    await tester.enterText(find.byType(TextField), '19501011234567');
    await tester.pump();
    expect(find.text('الرقم القومي غير صحيح'), findsOneWidget);

    await tester.enterText(find.byType(TextField), _validId);
    await tester.pump();
    expect(find.text('الرقم القومي غير صحيح'), findsNothing);
    expect(find.text('14/14'), findsOneWidget);
  });

  testWidgets('submits what was entered, with Western digits', (tester) async {
    _screen(tester);
    final submitted = <BookingDetails>[];
    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          onSubmit: submitted.add,
        ),
      ),
    );
    await _fillAll(tester, id: '٢٩٥٠١٠١١٢٣٤٥٦٧');

    expect(find.text(_monday), findsOneWidget);
    await _tap(tester, find.text(_submit));

    final details = submitted.single;
    expect(details.nationalId, _validId);
    expect(details.branch.id, staticBranches.first.id);
    expect(details.date, DateTime(2026, 12, 14));
    expect(details.time, '10:00');
    expect(find.text(_failureTitle), findsNothing);
  });

  testWidgets('the picker refuses today and weekends', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );

    // Today, then a Friday: the preselected first date stays.
    for (final day in ['13', '18']) {
      await _chooseDay(tester, day);
      expect(find.text(_monday), findsOneWidget, reason: 'day $day');
    }

    await _chooseDay(tester, '27');
    expect(find.text('الأحد، 27 ديسمبر 2026'), findsOneWidget);

    await _tap(tester, find.byType(DateField));
    final dialog = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(dialog.firstDate, DateTime(2026, 12, 14));
    expect(dialog.lastDate, DateTime(2026, 12, 27));
  });

  testWidgets('changing the branch or the date clears the time', (
    tester,
  ) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await tester.enterText(find.byType(TextField), _validId);
    await _chooseBranch(tester, 0);
    await _chooseDay(tester, '14');
    expect(find.text(_choosePrompt), findsOneWidget);

    await _chooseTime(tester, '10 صباحًا');
    expect(find.text('10 صباحًا'), findsOneWidget);
    expect(find.text(_choosePrompt), findsNothing);

    await _chooseBranch(tester, 1);
    expect(find.text('10 صباحًا'), findsNothing);
    expect(find.text(_choosePrompt), findsOneWidget);

    await _chooseTime(tester, '10 صباحًا');
    await _chooseDay(tester, '15');
    expect(find.text('10 صباحًا'), findsNothing);
    expect(find.text(_choosePrompt), findsOneWidget);
  });

  testWidgets('asks for a time when free slots are left', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          takenSlots: const {'09:00'},
        ),
      ),
    );
    await _chooseBranch(tester, 0);
    await _chooseDay(tester, '14');
    await _tap(tester, find.text(_submit));

    expect(find.text(_timeError), findsOneWidget);
    expect(find.text(_fullError), findsNothing);
    expect(find.text(_choosePrompt), findsOneWidget);
  });

  testWidgets('a taken slot cannot be chosen', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          takenSlots: const {'09:00'},
        ),
      ),
    );
    await _chooseBranch(tester, 0);
    await _chooseDay(tester, '14');
    await _openTimes(tester);

    await tester.tap(find.text('9 صباحًا').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    // The menu is still open: another slot can be picked from it.
    await tester.tap(find.text('9:15 صباحًا').last);
    await tester.pumpAndSettle();

    expect(find.text('9 صباحًا'), findsNothing);
    expect(find.text('9:15 صباحًا'), findsOneWidget);
  });

  testWidgets('screen readers hear a taken slot as unavailable', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _screen(tester);
    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          takenSlots: const {'09:00'},
        ),
      ),
    );
    await _chooseBranch(tester, 0);
    await _chooseDay(tester, '14');
    await _openTimes(tester);

    // The taken slot: disabled, and nothing to activate.
    expect(
      tester.getSemantics(find.text('9 صباحًا').last),
      isSemantics(
        label: '9 صباحًا',
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    // A free slot: enabled, and can be chosen.
    expect(
      tester.getSemantics(find.text('9:15 صباحًا').last),
      isSemantics(
        label: '9:15 صباحًا',
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('branch items keep their usual semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await _tap(tester, find.byType(BranchField));

    final name = staticBranches.first.name;
    expect(
      tester.getSemantics(find.text(name).last),
      isSemantics(label: name, hasEnabledState: false, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('screen readers hear each empty field with its label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await tester.pumpAndSettle();

    final id = _field(tester, 'الرقم القومي');
    expect(id.node, same(tester.getSemantics(find.byType(TextField))));
    expect(id.node, isSemantics(isTextField: true, value: ''));
    expect(id.lines.take(3), [
      'الرقم القومي',
      'أدخل 14 رقماً',
      'يُسمح بحجز قادم واحد فقط لكل رقم قومي',
    ]);

    final branch = _field(tester, 'اختر الفرع');
    expect(branch.node, isSemantics(isButton: true, hasTapAction: true));
    // The placeholder repeats the label, so it is not read a second time.
    expect(branch.lines, ['اختر الفرع']);

    final date = _field(tester, 'تاريخ الزيارة');
    expect(date.node, isSemantics(isButton: true, hasTapAction: true));
    expect(date.lines, [
      'تاريخ الزيارة',
      'اختر تاريخ الزيارة',
      'متاح من الأحد إلى الخميس فقط (الجمعة والسبت إجازة رسمية)',
    ]);

    final time = _field(tester, 'الموعد المتاح');
    expect(time.node, isSemantics(isButton: true, hasTapAction: false));
    expect(time.lines, [
      'الموعد المتاح',
      'اختر الفرع والتاريخ أولاً',
      'ساعات العمل من 9 صباحًا إلى 3 عصرًا',
    ]);
    semantics.dispose();
  });

  testWidgets('screen readers hear each filled field with its value', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await _fillAll(tester);

    final id = _field(tester, 'الرقم القومي');
    expect(id.node, isSemantics(isTextField: true, value: _validId));
    expect(id.lines.first, 'الرقم القومي');
    expect(id.lines, isNot(contains('أدخل 14 رقماً')));

    final branch = _field(tester, 'اختر الفرع');
    expect(branch.node, isSemantics(isButton: true, hasTapAction: true));
    expect(branch.lines, ['اختر الفرع', staticBranches.first.name]);
    expect(_field(tester, 'تاريخ الزيارة').lines.take(2), [
      'تاريخ الزيارة',
      _monday,
    ]);
    final time = _field(tester, 'الموعد المتاح');
    expect(time.node, isSemantics(isButton: true, hasTapAction: true));
    expect(time.lines.take(2), ['الموعد المتاح', '10 صباحًا']);
    semantics.dispose();
  });

  testWidgets('screen readers hear each error with its field', (tester) async {
    final semantics = tester.ensureSemantics();
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await _tap(tester, find.text(_submit));

    expect(
      _field(tester, 'الرقم القومي').lines,
      contains('يجب إدخال الرقم القومي المكون من 14 رقماً'),
    );
    expect(_field(tester, 'اختر الفرع').lines, [
      'اختر الفرع',
      'اختر فرع البنك الأهلي المصري',
      _branchError,
    ]);
    expect(_field(tester, 'تاريخ الزيارة').lines.last, _dateError);
    expect(_field(tester, 'الموعد المتاح').lines.last, _timeError);
    semantics.dispose();
  });

  testWidgets('clears a chosen slot that becomes taken', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await _fillAll(tester);

    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          takenSlots: const {'10:00'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('10 صباحًا'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('says when no slot is left', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          takenSlots: BookingSchedule.slots.toSet(),
        ),
      ),
    );
    await _chooseBranch(tester, 0);
    await _chooseDay(tester, '14');

    expect(find.text('لا توجد مواعيد متاحة'), findsOneWidget);
    await _tap(tester, find.text(_submit));
    expect(find.text(_fullError), findsOneWidget);
  });

  testWidgets('locks the form while submitting', (tester) async {
    _screen(tester);
    final submitted = <BookingDetails>[];
    Widget view({required bool isSubmitting}) => _app(
      BookingView(
        branches: staticBranches,
        schedule: _schedule,
        isSubmitting: isSubmitting,
        onSubmit: submitted.add,
      ),
    );

    await tester.pumpWidget(view(isSubmitting: false));
    await _fillAll(tester);
    await tester.pumpWidget(view(isSubmitting: true));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('جاري تأكيد الحجز...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('جاري التحقق'), findsOneWidget);
    expect(find.textContaining('يرجى الحضور'), findsNothing);
    expect(find.textContaining('يُسمح بحجز'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(find.text(_monday), findsOneWidget);
    expect(find.text('10 صباحًا'), findsOneWidget);

    await tester.tap(find.byType(DateField), warnIfMissed: false);
    await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(DatePickerDialog), findsNothing);
    expect(submitted, isEmpty);
  });

  testWidgets('shows why a booking failed', (tester) async {
    _screen(tester);
    await tester.pumpWidget(
      _app(
        BookingView(
          branches: staticBranches,
          schedule: _schedule,
          failureMessage: 'سبب الفشل',
        ),
      ),
    );

    expect(find.text(_failureTitle), findsOneWidget);
    expect(find.text('سبب الفشل'), findsOneWidget);
  });

  testWidgets('the success sheet masks the ID and closes', (tester) async {
    _screen(tester, const Size(390, 844));
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showBookingSuccessSheet(
                context,
                BookingDetails(
                  nationalId: _validId,
                  branch: staticBranches.first,
                  date: DateTime(2026, 12, 14),
                  time: '10:00',
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('open'));

    expect(find.text('تم حجز موعدك بنجاح'), findsOneWidget);
    expect(find.text('2950101•••••67'), findsOneWidget);
    expect(find.text(_validId), findsNothing);
    expect(find.text(staticBranches.first.name), findsOneWidget);
    expect(find.text(_monday), findsOneWidget);
    expect(find.text('10 صباحًا'), findsOneWidget);

    await _tap(tester, find.text('حسناً'));
    expect(find.text('تم حجز موعدك بنجاح'), findsNothing);
  });

  testWidgets('the header stays put while the form scrolls', (tester) async {
    _screen(tester, const Size(390, 700));
    tester.view.padding = const FakeViewPadding(top: 40);
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await tester.pumpAndSettle();
    final title = tester.getTopLeft(find.text('حجز موعد'));
    final label = tester.getTopLeft(find.text('الرقم القومي'));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('حجز موعد')), title);
    expect(tester.getTopLeft(find.text('الرقم القومي')).dy, lessThan(label.dy));
    // Nothing scrolls under the status bar.
    expect(tester.getTopLeft(find.byType(CustomScrollView)).dy, 40);
  });

  testWidgets('the header scrolls away when the keyboard leaves no room', (
    tester,
  ) async {
    _screen(tester, const Size(320, 568));
    await tester.pumpWidget(
      _app(BookingView(branches: staticBranches, schedule: _schedule)),
    );
    await tester.showKeyboard(find.byType(TextField));
    expect(find.byType(PinnedHeaderSliver), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();

    expect(find.byType(PinnedHeaderSliver), findsNothing);
    // The field was not rebuilt, so typing carries on.
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    _screen(tester, const Size(320, 568));
    await tester.pumpWidget(
      _app(
        BookingView(branches: staticBranches, schedule: _schedule),
        textScale: 2,
      ),
    );
    await tester.scrollUntilVisible(
      find.text(_submit),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, find.text(_submit));

    expect(tester.takeException(), isNull);
  });
}
