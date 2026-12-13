import 'package:flutter_test/flutter_test.dart';
import 'package:nbe_appointment_booking_app/features/booking/data/static_branches.dart';

void main() {
  // IDs are stored with bookings, so a change here must be deliberate.
  test('has the 14 approved branch IDs', () {
    expect(staticBranches.map((branch) => branch.id).toList(), [
      'cairo_el_sabeen',
      'cairo_sarayat_el_maadi',
      'cairo_merghany',
      'cairo_abo_dawood_el_zahery',
      'cairo_ahmed_fakhry',
      'cairo_ain_shams',
      'cairo_moqattam',
      'cairo_el_khamsin',
      'giza_dokki',
      'giza_sudan_street',
      'giza_citymark_mall',
      'giza_mostafa_kamel_faisal',
      'alex_moharram_bek',
      'alex_raml_second',
    ]);
  });

  test('every branch has its own Arabic name', () {
    final names = staticBranches.map((branch) => branch.name).toSet();
    expect(names, hasLength(staticBranches.length));
    for (final name in names) {
      expect(name, matches(RegExp(r'[؀-ۿ]')));
    }
  });
}
