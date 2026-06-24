// Test di base sulla logica dei range di date della dashboard.

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_controlpanel/core/utils/date_ranges.dart';

void main() {
  final now = DateTime(2026, 6, 24); // mercoledì

  test('giorno precedente', () {
    final r = DateRanges.resolve(DateRangePreset.giornoPrecedente, now: now);
    expect(r.from, DateTime(2026, 6, 23));
    expect(r.to, DateTime(2026, 6, 23));
  });

  test('mese in corso', () {
    final r = DateRanges.resolve(DateRangePreset.meseInCorso, now: now);
    expect(r.from, DateTime(2026, 6, 1));
    expect(r.to, DateTime(2026, 6, 30));
  });

  test('trimestre in corso (Q2)', () {
    final r = DateRanges.resolve(DateRangePreset.trimestreInCorso, now: now);
    expect(r.from, DateTime(2026, 4, 1));
    expect(r.to, DateTime(2026, 6, 30));
  });

  test('anno specifico', () {
    final r = DateRanges.resolve(
      DateRangePreset.annoSpecifico,
      anchor: DateTime(2024, 3, 15),
      now: now,
    );
    expect(r.from, DateTime(2024, 1, 1));
    expect(r.to, DateTime(2024, 12, 31));
  });

  test('settimana precedente (lun-dom)', () {
    final r = DateRanges.resolve(DateRangePreset.settimanaPrecedente, now: now);
    expect(r.from, DateTime(2026, 6, 15)); // lunedì
    expect(r.to, DateTime(2026, 6, 21)); // domenica
  });
}
