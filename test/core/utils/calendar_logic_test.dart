import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/utils/calendar_logic.dart';

void main() {
  group('AppCalendarState (Turkish Calendar Logic)', () {
    test('builds 42-cell Monday-first month grid with leap year support', () {
      // Şubat 2024: 1 Şubat Perşembe (weekday=4 -> 3 öncü gün), 29 gün
      final state = AppCalendarState.initial(
        firstDate: DateTime(2020, 1, 1),
        lastDate: DateTime(2030, 12, 31),
        initialDate: DateTime(2024, 2, 29),
        today: DateTime(2024, 2, 10),
      );

      expect(state.displayedMonthYearLabel, 'Şubat 2024');
      expect(
        AppCalendarState.formatTurkishLong(state.selectedDate!),
        '29 Şubat 2024',
      );
      expect(AppCalendarState.daysInMonth(2024, 2), 29);
      expect(AppCalendarState.daysInMonth(2025, 2), 28);

      final grid = state.buildMonthGrid();
      expect(grid.length, 42);
      // İlk sütun Pazartesi (29 Ocak 2024)
      expect(grid.first.date.weekday, DateTime.monday);
      expect(grid.first.date, DateTime(2024, 1, 29));
      expect(grid.first.isCurrentMonth, isFalse);

      // 1 Şubat indeks 3'te olmalı
      expect(grid[3].date, DateTime(2024, 2, 1));
      expect(grid[3].isCurrentMonth, isTrue);

      // Seçili gün ve bugün işaretleri
      final selectedCell = grid.firstWhere((c) => c.isSelected);
      expect(selectedCell.date, DateTime(2024, 2, 29));
      final todayCell = grid.firstWhere((c) => c.isToday);
      expect(todayCell.date, DateTime(2024, 2, 10));
    });

    test('enforces firstDate..lastDate bounds on selection and navigation', () {
      final first = DateTime(2026, 6, 10);
      final last = DateTime(2026, 7, 10);

      final state = AppCalendarState.initial(
        firstDate: first,
        lastDate: last,
        initialDate: DateTime(2026, 5, 1), // aralık dışı -> firstDate'e kırpılır
        today: DateTime(2026, 6, 9),
      );

      expect(state.selectedDate, first);
      expect(state.isTodaySelectable, isFalse);
      expect(state.canGoPreviousMonth, isFalse);
      expect(state.canGoNextMonth, isTrue);

      // Aralık dışı gün seçimi yoksayılır
      final unchanged = state.selectDay(DateTime(2026, 6, 9));
      expect(unchanged.selectedDate, first);

      // Sonraki aya geçiş (Temmuz 2026)
      final july = state.nextMonth();
      expect(july.displayedMonthYearLabel, 'Temmuz 2026');
      expect(july.canGoNextMonth, isFalse);
      expect(july.canGoPreviousMonth, isTrue);

      // 10 Temmuz seçilebilir, 11 Temmuz seçilemez
      expect(july.isDateSelectable(DateTime(2026, 7, 10)), isTrue);
      expect(july.isDateSelectable(DateTime(2026, 7, 11)), isFalse);
      expect(july.selectDay(DateTime(2026, 7, 10)).selectedDate, last);
      expect(july.selectDay(DateTime(2026, 7, 11)).selectedDate, first);
    });

    test('transitions between days, months, and years views cleanly', () {
      final state = AppCalendarState.initial(
        firstDate: DateTime(1990, 1, 1),
        lastDate: DateTime(2026, 12, 31),
        initialDate: DateTime(2024, 5, 15),
        today: DateTime(2026, 12, 4),
      );

      expect(state.viewMode, CalendarViewMode.days);
      final monthsView = state.toggleViewMode();
      expect(monthsView.viewMode, CalendarViewMode.months);
      expect(monthsView.buildMonthCells().length, 12);

      final yearsView = monthsView.toggleViewMode();
      expect(yearsView.viewMode, CalendarViewMode.years);
      expect(yearsView.buildYearCells().length, AppCalendarState.yearGridSize);

      final prevDecade = yearsView.previousYearPage();
      expect(prevDecade.yearPageStart, yearsView.yearPageStart - 12);

      final pickedYear = yearsView.selectYear(2021);
      expect(pickedYear.displayedMonth.year, 2021);
      expect(pickedYear.viewMode, CalendarViewMode.months);

      final pickedMonth = pickedYear.selectMonth(11);
      expect(pickedMonth.displayedMonth, DateTime(2021, 11));
      expect(pickedMonth.displayedMonthYearLabel, 'Kasım 2021');
      expect(pickedMonth.viewMode, CalendarViewMode.days);

      final atToday = pickedMonth.goToToday();
      expect(atToday.selectedDate, DateTime(2026, 12, 4));
      expect(atToday.displayedMonth, DateTime(2026, 12));
    });
  });
}
