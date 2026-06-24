import 'package:intl/intl.dart';

/// Tipologie di preset per il filtro temporale della dashboard.
enum DateRangePreset {
  giornoPrecedente,
  giornoSpecifico,
  settimanaPrecedente,
  settimanaSpecifica,
  meseInCorso,
  meseSpecifico,
  trimestreInCorso,
  trimestreSpecifico,
  annoInCorso,
  annoSpecifico,
}

extension DateRangePresetInfo on DateRangePreset {
  String get label {
    switch (this) {
      case DateRangePreset.giornoPrecedente:
        return 'Giorno precedente';
      case DateRangePreset.giornoSpecifico:
        return 'Giorno specifico';
      case DateRangePreset.settimanaPrecedente:
        return 'Settimana precedente';
      case DateRangePreset.settimanaSpecifica:
        return 'Settimana specifica';
      case DateRangePreset.meseInCorso:
        return 'Mese in corso';
      case DateRangePreset.meseSpecifico:
        return 'Mese specifico';
      case DateRangePreset.trimestreInCorso:
        return 'Trimestre in corso';
      case DateRangePreset.trimestreSpecifico:
        return 'Trimestre specifico';
      case DateRangePreset.annoInCorso:
        return 'Anno in corso';
      case DateRangePreset.annoSpecifico:
        return 'Anno specifico';
    }
  }

  /// Indica se il preset necessita di una data/periodo scelto dall'utente.
  bool get requiresAnchor {
    switch (this) {
      case DateRangePreset.giornoSpecifico:
      case DateRangePreset.settimanaSpecifica:
      case DateRangePreset.meseSpecifico:
      case DateRangePreset.trimestreSpecifico:
      case DateRangePreset.annoSpecifico:
        return true;
      default:
        return false;
    }
  }
}

/// Intervallo di date (estremi inclusi) risolto da un preset.
class DateRange {
  final DateTime from;
  final DateTime to;

  const DateRange(this.from, this.to);

  String get label {
    final f = DateFormat('dd/MM/yyyy');
    if (_sameDay(from, to)) return f.format(from);
    return '${f.format(from)} – ${f.format(to)}';
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Calcola l'intervallo di date corrispondente a un preset.
///
/// [anchor] è la data di riferimento per i preset "specifici"
/// (es. un giorno scelto, un giorno appartenente alla settimana, ecc.).
/// Per i preset "in corso"/"precedente" viene usato [now] (default: oggi).
class DateRanges {
  static DateRange resolve(
    DateRangePreset preset, {
    DateTime? anchor,
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final a = _dateOnly(anchor ?? today);

    switch (preset) {
      case DateRangePreset.giornoPrecedente:
        final d = today.subtract(const Duration(days: 1));
        return DateRange(d, d);

      case DateRangePreset.giornoSpecifico:
        return DateRange(a, a);

      case DateRangePreset.settimanaPrecedente:
        final startThisWeek = _startOfWeek(today);
        final start = startThisWeek.subtract(const Duration(days: 7));
        return DateRange(start, start.add(const Duration(days: 6)));

      case DateRangePreset.settimanaSpecifica:
        final start = _startOfWeek(a);
        return DateRange(start, start.add(const Duration(days: 6)));

      case DateRangePreset.meseInCorso:
        return DateRange(
          DateTime(today.year, today.month, 1),
          _endOfMonth(today.year, today.month),
        );

      case DateRangePreset.meseSpecifico:
        return DateRange(
          DateTime(a.year, a.month, 1),
          _endOfMonth(a.year, a.month),
        );

      case DateRangePreset.trimestreInCorso:
        return _quarter(today.year, today.month);

      case DateRangePreset.trimestreSpecifico:
        return _quarter(a.year, a.month);

      case DateRangePreset.annoInCorso:
        return DateRange(
          DateTime(today.year, 1, 1),
          DateTime(today.year, 12, 31),
        );

      case DateRangePreset.annoSpecifico:
        return DateRange(
          DateTime(a.year, 1, 1),
          DateTime(a.year, 12, 31),
        );
    }
  }

  // ───── helpers ─────
  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Lunedì come primo giorno della settimana.
  static DateTime _startOfWeek(DateTime d) =>
      _dateOnly(d).subtract(Duration(days: d.weekday - DateTime.monday));

  static DateTime _endOfMonth(int year, int month) =>
      DateTime(year, month + 1, 0);

  static DateRange _quarter(int year, int month) {
    final firstMonth = ((month - 1) ~/ 3) * 3 + 1;
    return DateRange(
      DateTime(year, firstMonth, 1),
      _endOfMonth(year, firstMonth + 2),
    );
  }
}
