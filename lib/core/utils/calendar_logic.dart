import 'package:equatable/equatable.dart';

import '../constants/strings.dart';

/// Özel Türkçe takvim bileşeninin görünüm modları.
enum CalendarViewMode {
  days,
  months,
  years,
}

/// Takvim ay ızgarasındaki (6×7 = 42 hücre) tek bir gün hücresi modeli.
class CalendarDayCell extends Equatable {
  const CalendarDayCell({
    required this.date,
    required this.isCurrentMonth,
    required this.isToday,
    required this.isSelected,
    required this.isSelectable,
  });

  final DateTime date;
  final bool isCurrentMonth;
  final bool isToday;
  final bool isSelected;
  final bool isSelectable;

  @override
  List<Object?> get props => [
        date,
        isCurrentMonth,
        isToday,
        isSelected,
        isSelectable,
      ];
}

/// Yıl seçici ızgarasındaki tek bir yıl hücresi modeli.
class CalendarYearCell extends Equatable {
  const CalendarYearCell({
    required this.year,
    required this.isSelected,
    required this.isCurrentYear,
    required this.isSelectable,
  });

  final int year;
  final bool isSelected;
  final bool isCurrentYear;
  final bool isSelectable;

  @override
  List<Object?> get props => [year, isSelected, isCurrentYear, isSelectable];
}

/// Ay seçici ızgarasındaki tek bir ay hücresi modeli.
class CalendarMonthCell extends Equatable {
  const CalendarMonthCell({
    required this.month,
    required this.label,
    required this.shortLabel,
    required this.isSelected,
    required this.isSelectable,
  });

  final int month;
  final String label;
  final String shortLabel;
  final bool isSelected;
  final bool isSelectable;

  @override
  List<Object?> get props => [month, label, shortLabel, isSelected, isSelectable];
}

/// Özel Türkçe takvimin UI'dan tamamen bağımsız saf durum modeli ve iş mantığı.
///
/// Tüm tarih normalizasyonu, sınır denetimleri (`firstDate`..`lastDate`),
/// Pazartesi başlangıçlı 6×7 gün ızgarası üretimi, ay/yıl gezinme ve seçim
/// geçişleri bu sınıfta yürütülür; `AppCalendarPicker` yalnızca bu durumu çizer.
class AppCalendarState extends Equatable {
  const AppCalendarState._({
    required this.firstDate,
    required this.lastDate,
    required this.today,
    required this.displayedMonth,
    required this.selectedDate,
    required this.viewMode,
    required this.yearPageStart,
  });

  static const int yearGridSize = 12;
  static const int gridRowCount = 6;
  static const int gridColumnCount = 7;

  /// Verilen aralık ve başlangıç tarihine göre geçerli bir başlangıç durumu üretir.
  factory AppCalendarState.initial({
    required DateTime firstDate,
    required DateTime lastDate,
    DateTime? initialDate,
    DateTime? today,
  }) {
    final normFirst = normalizeDate(firstDate);
    final rawLast = normalizeDate(lastDate);
    final normLast = rawLast.isBefore(normFirst) ? normFirst : rawLast;
    final normToday = normalizeDate(today ?? DateTime.now());

    final clampedSelection = initialDate != null
        ? clampDate(normalizeDate(initialDate), normFirst, normLast)
        : null;
    final anchor = clampedSelection ?? clampDate(normToday, normFirst, normLast);
    final displayedMonth = DateTime(anchor.year, anchor.month);

    return AppCalendarState._(
      firstDate: normFirst,
      lastDate: normLast,
      today: normToday,
      displayedMonth: displayedMonth,
      selectedDate: clampedSelection,
      viewMode: CalendarViewMode.days,
      yearPageStart: computeYearPageStart(displayedMonth.year),
    );
  }

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime today;
  final DateTime displayedMonth;
  final DateTime? selectedDate;
  final CalendarViewMode viewMode;
  final int yearPageStart;

  /// Saat/dakika/saniye bileşenlerini atıp yerel takvim gününe indirger.
  static DateTime normalizeDate(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// İki tarihin aynı takvim günü olup olmadığını kontrol eder.
  static bool isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Tarihi `[min, max]` aralığına kırpar.
  static DateTime clampDate(DateTime value, DateTime min, DateTime max) {
    if (value.isBefore(min)) return min;
    if (value.isAfter(max)) return max;
    return value;
  }

  /// Belirtilen yıl ve ayın toplam gün sayısını döndürür (artık yıllar dahil).
  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// 12 yıllık sayfa başlangıç yılını hesaplar (örn. 2024 -> 2016 veya 2020 bloğu).
  static int computeYearPageStart(int year) {
    return year - (year % yearGridSize);
  }

  /// Ay adını Türkçe olarak döndürür (`1` -> `Ocak`, `12` -> `Aralık`).
  static String monthName(int month) {
    final clamped = month.clamp(1, 12);
    return AppStrings.calendarMonths[clamped - 1];
  }

  /// Kısa Türkçe ay adını döndürür (`1` -> `Oca`).
  static String monthShortName(int month) {
    final clamped = month.clamp(1, 12);
    return AppStrings.calendarMonthsShort[clamped - 1];
  }

  /// Seçili tarihi başlıkta göstermek için Türkçe uzun biçime çevirir (`15 Haziran 2024`).
  static String formatTurkishLong(DateTime date) {
    final d = normalizeDate(date);
    return '${d.day} ${monthName(d.month)} ${d.year}';
  }

  /// Seçili ay ve yıl başlığı (`Haziran 2024`).
  String get displayedMonthYearLabel =>
      '${monthName(displayedMonth.month)} ${displayedMonth.year}';

  /// Yıl seçicide görünen aralık başlığı (`2016 - 2027`).
  String get yearRangeLabel =>
      '$yearPageStart - ${yearPageStart + yearGridSize - 1}';

  /// Verilen gün `[firstDate, lastDate]` içinde seçilebilir mi?
  bool isDateSelectable(DateTime date) {
    final d = normalizeDate(date);
    return !d.isBefore(firstDate) && !d.isAfter(lastDate);
  }

  /// Verilen yıl/ay içinde en az bir seçilebilir gün var mı?
  bool isMonthSelectable(int year, int month) {
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month, daysInMonth(year, month));
    return !monthEnd.isBefore(firstDate) && !monthStart.isAfter(lastDate);
  }

  /// Verilen yıl içinde en az bir seçilebilir gün var mı?
  bool isYearSelectable(int year) {
    return year >= firstDate.year && year <= lastDate.year;
  }

  bool get isTodaySelectable => isDateSelectable(today);

  bool get canGoPreviousMonth {
    final prev = DateTime(displayedMonth.year, displayedMonth.month - 1);
    return isMonthSelectable(prev.year, prev.month);
  }

  bool get canGoNextMonth {
    final next = DateTime(displayedMonth.year, displayedMonth.month + 1);
    return isMonthSelectable(next.year, next.month);
  }

  bool get canGoPreviousYear => isYearSelectable(displayedMonth.year - 1);

  bool get canGoNextYear => isYearSelectable(displayedMonth.year + 1);

  bool get canGoPreviousYearPage => yearPageStart > firstDate.year;

  bool get canGoNextYearPage => yearPageStart + yearGridSize <= lastDate.year;

  /// Pazartesi (`DateTime.monday`) başlangıçlı 6×7 = 42 hücrelik ay ızgarası üretir.
  List<CalendarDayCell> buildMonthGrid() {
    final firstOfMonth = DateTime(displayedMonth.year, displayedMonth.month, 1);
    // DateTime.weekday: Pazartesi=1 .. Pazar=7 -> Pazartesi offseti = weekday - 1
    final leadingDays = firstOfMonth.weekday - DateTime.monday;
    final gridStart = DateTime(
      firstOfMonth.year,
      firstOfMonth.month,
      1 - leadingDays,
    );

    const totalCells = gridRowCount * gridColumnCount;
    final cells = <CalendarDayCell>[];
    for (var i = 0; i < totalCells; i++) {
      final date = DateTime(
        gridStart.year,
        gridStart.month,
        gridStart.day + i,
      );
      final isCurrentMonth = date.year == displayedMonth.year &&
          date.month == displayedMonth.month;
      cells.add(
        CalendarDayCell(
          date: date,
          isCurrentMonth: isCurrentMonth,
          isToday: isSameDay(date, today),
          isSelected: isSameDay(date, selectedDate),
          isSelectable: isDateSelectable(date),
        ),
      );
    }
    return List<CalendarDayCell>.unmodifiable(cells);
  }

  /// Görüntülenen yıl için 12 aylık hücre listesi üretir.
  List<CalendarMonthCell> buildMonthCells() {
    return List<CalendarMonthCell>.generate(12, (index) {
      final month = index + 1;
      return CalendarMonthCell(
        month: month,
        label: monthName(month),
        shortLabel: monthShortName(month),
        isSelected: displayedMonth.month == month,
        isSelectable: isMonthSelectable(displayedMonth.year, month),
      );
    }, growable: false);
  }

  /// Aktif 12 yıllık sayfa için yıl hücreleri üretir.
  List<CalendarYearCell> buildYearCells() {
    return List<CalendarYearCell>.generate(yearGridSize, (index) {
      final year = yearPageStart + index;
      return CalendarYearCell(
        year: year,
        isSelected: displayedMonth.year == year,
        isCurrentYear: year == today.year,
        isSelectable: isYearSelectable(year),
      );
    }, growable: false);
  }

  /// Gün seçer; seçilebilir değilse mevcut durumu korur.
  AppCalendarState selectDay(DateTime date) {
    final norm = normalizeDate(date);
    if (!isDateSelectable(norm)) return this;
    return _copyWith(
      selectedDate: norm,
      displayedMonth: DateTime(norm.year, norm.month),
      viewMode: CalendarViewMode.days,
      yearPageStart: computeYearPageStart(norm.year),
    );
  }

  /// Bugünü seçer ve bugünün ayına gider (bugün aralık dışındaysa değişiklik yapmaz).
  AppCalendarState goToToday() {
    if (!isTodaySelectable) return this;
    return selectDay(today);
  }

  /// Bir önceki aya geçer.
  AppCalendarState previousMonth() {
    if (!canGoPreviousMonth) return this;
    final prev = DateTime(displayedMonth.year, displayedMonth.month - 1);
    return _copyWith(
      displayedMonth: prev,
      yearPageStart: computeYearPageStart(prev.year),
    );
  }

  /// Bir sonraki aya geçer.
  AppCalendarState nextMonth() {
    if (!canGoNextMonth) return this;
    final next = DateTime(displayedMonth.year, displayedMonth.month + 1);
    return _copyWith(
      displayedMonth: next,
      yearPageStart: computeYearPageStart(next.year),
    );
  }

  /// Ay seçici modunda bir önceki yıla geçer.
  AppCalendarState previousYear() {
    if (!canGoPreviousYear) return this;
    return _focusYear(displayedMonth.year - 1, targetMode: viewMode);
  }

  /// Ay seçici modunda bir sonraki yıla geçer.
  AppCalendarState nextYear() {
    if (!canGoNextYear) return this;
    return _focusYear(displayedMonth.year + 1, targetMode: viewMode);
  }

  /// Yıl seçicide önceki 12 yıllık sayfaya geçer.
  AppCalendarState previousYearPage() {
    if (!canGoPreviousYearPage) return this;
    return _copyWith(yearPageStart: yearPageStart - yearGridSize);
  }

  /// Yıl seçicide sonraki 12 yıllık sayfaya geçer.
  AppCalendarState nextYearPage() {
    if (!canGoNextYearPage) return this;
    return _copyWith(yearPageStart: yearPageStart + yearGridSize);
  }

  /// Başlıktaki ay/yıl düğmesine basınca görünüm modunu döngüsel değiştirir:
  /// `days -> months -> years -> days`.
  AppCalendarState toggleViewMode() {
    final nextMode = switch (viewMode) {
      CalendarViewMode.days => CalendarViewMode.months,
      CalendarViewMode.months => CalendarViewMode.years,
      CalendarViewMode.years => CalendarViewMode.days,
    };
    return _copyWith(
      viewMode: nextMode,
      yearPageStart: computeYearPageStart(displayedMonth.year),
    );
  }

  /// Belirli bir görünüm moduna geçer.
  AppCalendarState setViewMode(CalendarViewMode mode) {
    return _copyWith(
      viewMode: mode,
      yearPageStart: computeYearPageStart(displayedMonth.year),
    );
  }

  /// Ay seçiciden bir ay seçer ve gün görünümüne döner.
  AppCalendarState selectMonth(int month) {
    if (!isMonthSelectable(displayedMonth.year, month)) return this;
    return _copyWith(
      displayedMonth: DateTime(displayedMonth.year, month),
      viewMode: CalendarViewMode.days,
    );
  }

  /// Yıl seçiciden bir yıl seçer ve ay görünümüne (tek ay geçerliyse gün görünümüne) geçer.
  AppCalendarState selectYear(int year) {
    if (!isYearSelectable(year)) return this;
    return _focusYear(year, targetMode: CalendarViewMode.months);
  }

  AppCalendarState _focusYear(
    int year, {
    required CalendarViewMode targetMode,
  }) {
    var targetMonth = displayedMonth.month;
    if (!isMonthSelectable(year, targetMonth)) {
      if (year == firstDate.year && targetMonth < firstDate.month) {
        targetMonth = firstDate.month;
      } else if (year == lastDate.year && targetMonth > lastDate.month) {
        targetMonth = lastDate.month;
      } else {
        for (var m = 1; m <= 12; m++) {
          if (isMonthSelectable(year, m)) {
            targetMonth = m;
            break;
          }
        }
      }
    }
    return _copyWith(
      displayedMonth: DateTime(year, targetMonth),
      viewMode: targetMode,
      yearPageStart: computeYearPageStart(year),
    );
  }

  AppCalendarState _copyWith({
    DateTime? displayedMonth,
    Object? selectedDate = _calendarUnset,
    CalendarViewMode? viewMode,
    int? yearPageStart,
  }) {
    return AppCalendarState._(
      firstDate: firstDate,
      lastDate: lastDate,
      today: today,
      displayedMonth: displayedMonth ?? this.displayedMonth,
      selectedDate: identical(selectedDate, _calendarUnset)
          ? this.selectedDate
          : selectedDate as DateTime?,
      viewMode: viewMode ?? this.viewMode,
      yearPageStart: yearPageStart ?? this.yearPageStart,
    );
  }

  @override
  List<Object?> get props => [
        firstDate,
        lastDate,
        today,
        displayedMonth,
        selectedDate,
        viewMode,
        yearPageStart,
      ];
}

const Object _calendarUnset = Object();
