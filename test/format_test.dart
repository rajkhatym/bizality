import 'package:bizality_v2/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tsh', () {
    expect(tsh(1250000), 'TSh 1,250,000');
    expect(tshShort(1033000), 'TSh 1.03M');
  });

  test('initials', () {
    expect(initials('Rajab Salum'), 'RS');
    expect(initials('neema'), 'N');
    expect(initials('  '), '?');
  });

  test('dayLabel', () {
    final now = DateTime(2026, 12, 6, 15);
    expect(dayLabel(DateTime(2026, 12, 6, 8), now: now), 'Leo');
    expect(dayLabel(DateTime(2026, 12, 5, 23), now: now), 'Jana');
    expect(dayLabel(DateTime(2026, 12, 1), now: now), '1 Dec 2026');
  });
}
