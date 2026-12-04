import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';
import '../utils/calendar_logic.dart';
import 'app_button.dart';

/// KİK App monokrom (siyah-beyaz-gri), %100 Türkçe özel takvim bileşeni.
///
/// Uygulamadaki tüm tarih seçimleri (`CreateCampaignPage` bitiş tarihi,
/// `CvFormPage` iş deneyimi başlangıç/bitiş tarihleri vb.) standart Material
/// `showDatePicker` yerine bu bileşeni kullanır. Tüm tarih ve ızgara mantığı
/// [AppCalendarState] içinde UI'dan ayrı tutulur.
class AppCalendarPicker extends StatefulWidget {
  const AppCalendarPicker({
    super.key,
    required this.firstDate,
    required this.lastDate,
    this.initialDate,
    this.today,
    this.title,
    this.onConfirm,
    this.onCancel,
  });

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime? initialDate;
  final DateTime? today;
  final String? title;
  final ValueChanged<DateTime>? onConfirm;
  final VoidCallback? onCancel;

  /// Özel Türkçe monokrom takvimi diyalog olarak açar ve seçilen günü döndürür.
  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime firstDate,
    required DateTime lastDate,
    DateTime? initialDate,
    DateTime? today,
    String? title,
  }) {
    return showDialog<DateTime>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: AppPaddings.dialogInset,
          backgroundColor: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: AppPaddings.borderRadiusLg,
            side: const BorderSide(
              color: AppColors.border,
              width: AppPaddings.borderWidth,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppPaddings.maxContentWidth,
            ),
            child: AppCalendarPicker(
              firstDate: firstDate,
              lastDate: lastDate,
              initialDate: initialDate,
              today: today,
              title: title,
              onCancel: () => Navigator.of(dialogContext).pop(),
              onConfirm: (date) => Navigator.of(dialogContext).pop(date),
            ),
          ),
        );
      },
    );
  }

  @override
  State<AppCalendarPicker> createState() => _AppCalendarPickerState();
}

class _AppCalendarPickerState extends State<AppCalendarPicker> {
  late AppCalendarState _state;

  @override
  void initState() {
    super.initState();
    _state = AppCalendarState.initial(
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      initialDate: widget.initialDate,
      today: widget.today,
    );
  }

  void _updateState(AppCalendarState next) {
    if (next == _state) return;
    setState(() => _state = next);
  }

  @override
  Widget build(BuildContext context) {
    final headerTitle = (widget.title ?? '').trim().isNotEmpty
        ? widget.title!.trim()
        : AppStrings.calendarTitleDefault;
    final selectedText = _state.selectedDate != null
        ? AppCalendarState.formatTurkishLong(_state.selectedDate!)
        : AppStrings.cvPickDateHint;

    return Padding(
      padding: AppPaddings.card,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Üst başlık + seçili tarih özeti
          Text(
            headerTitle.toUpperCase(),
            style: AppStyles.sectionLabel,
          ),
          const SizedBox(height: AppPaddings.xxs),
          Text(
            selectedText,
            style: AppStyles.titleMedium.copyWith(
              color: _state.selectedDate != null
                  ? AppColors.textPrimary
                  : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppPaddings.sm),
          const Divider(),
          const SizedBox(height: AppPaddings.sm),

          // Ay / yıl gezinme çubuğu
          _CalendarNavHeader(
            state: _state,
            onToggleMode: () => _updateState(_state.toggleViewMode()),
            onPrevious: () => _updateState(
              switch (_state.viewMode) {
                CalendarViewMode.days => _state.previousMonth(),
                CalendarViewMode.months => _state.previousYear(),
                CalendarViewMode.years => _state.previousYearPage(),
              },
            ),
            onNext: () => _updateState(
              switch (_state.viewMode) {
                CalendarViewMode.days => _state.nextMonth(),
                CalendarViewMode.months => _state.nextYear(),
                CalendarViewMode.years => _state.nextYearPage(),
              },
            ),
          ),
          const SizedBox(height: AppPaddings.sm),

          // İçerik: Günler / Aylar / Yıllar ızgarası
          switch (_state.viewMode) {
            CalendarViewMode.days => _DaysGrid(
                cells: _state.buildMonthGrid(),
                onSelectDay: (day) => _updateState(_state.selectDay(day)),
              ),
            CalendarViewMode.months => _MonthsGrid(
                cells: _state.buildMonthCells(),
                onSelectMonth: (month) =>
                    _updateState(_state.selectMonth(month)),
              ),
            CalendarViewMode.years => _YearsGrid(
                cells: _state.buildYearCells(),
                onSelectYear: (year) => _updateState(_state.selectYear(year)),
              ),
          },

          const SizedBox(height: AppPaddings.md),
          const Divider(),
          const SizedBox(height: AppPaddings.sm),

          // Alt aksiyon satırı: Bugün (uygunsa), İptal, Seç
          Row(
            children: [
              if (_state.isTodaySelectable)
                TextButton(
                  onPressed: () => _updateState(_state.goToToday()),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppPaddings.xs,
                      vertical: AppPaddings.xxs,
                    ),
                  ),
                  child: Text(
                    AppStrings.calendarTodayButton,
                    style: AppStyles.labelLarge,
                  ),
                ),
              const Spacer(),
              AppButton(
                label: AppStrings.calendarCancelButton,
                variant: AppButtonVariant.secondary,
                isExpanded: false,
                isCompact: true,
                onPressed: widget.onCancel,
              ),
              const SizedBox(width: AppPaddings.xs),
              AppButton(
                label: AppStrings.calendarSelectButton,
                isExpanded: false,
                isCompact: true,
                onPressed: _state.selectedDate == null
                    ? null
                    : () => widget.onConfirm?.call(_state.selectedDate!),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalendarNavHeader extends StatelessWidget {
  const _CalendarNavHeader({
    required this.state,
    required this.onToggleMode,
    required this.onPrevious,
    required this.onNext,
  });

  final AppCalendarState state;
  final VoidCallback onToggleMode;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final centerLabel = switch (state.viewMode) {
      CalendarViewMode.days => state.displayedMonthYearLabel,
      CalendarViewMode.months => '${state.displayedMonth.year}',
      CalendarViewMode.years => state.yearRangeLabel,
    };

    final canPrev = switch (state.viewMode) {
      CalendarViewMode.days => state.canGoPreviousMonth,
      CalendarViewMode.months => state.canGoPreviousYear,
      CalendarViewMode.years => state.canGoPreviousYearPage,
    };

    final canNext = switch (state.viewMode) {
      CalendarViewMode.days => state.canGoNextMonth,
      CalendarViewMode.months => state.canGoNextYear,
      CalendarViewMode.years => state.canGoNextYearPage,
    };

    final prevTooltip = state.viewMode == CalendarViewMode.years
        ? AppStrings.calendarPreviousYearsTooltip
        : AppStrings.calendarPreviousMonthTooltip;
    final nextTooltip = state.viewMode == CalendarViewMode.years
        ? AppStrings.calendarNextYearsTooltip
        : AppStrings.calendarNextMonthTooltip;

    return Row(
      children: [
        _NavIconButton(
          icon: Icons.chevron_left,
          tooltip: prevTooltip,
          onPressed: canPrev ? onPrevious : null,
        ),
        Expanded(
          child: Center(
            child: InkWell(
              onTap: onToggleMode,
              borderRadius: AppPaddings.borderRadiusSm,
              child: Tooltip(
                message: AppStrings.calendarSelectMonthYearTooltip,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppPaddings.sm,
                    vertical: AppPaddings.xs,
                  ),
                  decoration: AppStyles.subtleSurfaceDecoration,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        centerLabel,
                        style: AppStyles.titleSmall,
                      ),
                      const SizedBox(width: AppPaddings.xxs),
                      Icon(
                        state.viewMode == CalendarViewMode.days
                            ? Icons.keyboard_arrow_down
                            : Icons.keyboard_arrow_up,
                        size: AppPaddings.iconSm,
                        color: AppColors.textPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _NavIconButton(
          icon: Icons.chevron_right,
          tooltip: nextTooltip,
          onPressed: canNext ? onNext : null,
        ),
      ],
    );
  }
}

class _NavIconButton extends StatelessWidget {
  const _NavIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(
        icon,
        size: AppPaddings.iconMd,
        color: enabled ? AppColors.textPrimary : AppColors.textDisabled,
      ),
    );
  }
}

class _DaysGrid extends StatelessWidget {
  const _DaysGrid({
    required this.cells,
    required this.onSelectDay,
  });

  final List<CalendarDayCell> cells;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Haftanın günleri (Pzt - Paz)
        Row(
          children: AppStrings.calendarWeekdaysShort
              .map(
                (label) => Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppPaddings.xxs,
                      ),
                      child: Text(
                        label,
                        style: AppStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
        const SizedBox(height: AppPaddings.xxs),
        // 6 satır × 7 sütun gün ızgarası
        ...List.generate(AppCalendarState.gridRowCount, (row) {
          final start = row * AppCalendarState.gridColumnCount;
          final rowCells = cells.sublist(
            start,
            start + AppCalendarState.gridColumnCount,
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: AppPaddings.xxs),
            child: Row(
              children: rowCells
                  .map(
                    (cell) => Expanded(
                      child: _DayCellTile(
                        cell: cell,
                        onTap: cell.isSelectable
                            ? () => onSelectDay(cell.date)
                            : null,
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          );
        }),
      ],
    );
  }
}

class _DayCellTile extends StatelessWidget {
  const _DayCellTile({
    required this.cell,
    required this.onTap,
  });

  final CalendarDayCell cell;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor;
    final Color textColor;
    final BoxBorder? border;

    if (cell.isSelected) {
      backgroundColor = AppColors.primary;
      textColor = AppColors.onPrimary;
      border = null;
    } else if (cell.isToday && cell.isCurrentMonth) {
      backgroundColor = AppColors.surfaceLow;
      textColor = cell.isSelectable
          ? AppColors.textPrimary
          : AppColors.textDisabled;
      border = Border.all(
        color: AppColors.borderFocused,
        width: AppPaddings.borderWidthThick,
      );
    } else if (!cell.isSelectable) {
      backgroundColor = AppColors.surface;
      textColor = AppColors.textDisabled;
      border = null;
    } else if (!cell.isCurrentMonth) {
      backgroundColor = AppColors.surface;
      textColor = AppColors.textMuted;
      border = null;
    } else {
      backgroundColor = AppColors.surface;
      textColor = AppColors.textPrimary;
      border = null;
    }

    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppPaddings.borderRadiusFull,
        child: Container(
          width: AppPaddings.buttonHeightSmall - AppPaddings.xxs,
          height: AppPaddings.buttonHeightSmall - AppPaddings.xxs,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
            border: border,
          ),
          child: Text(
            '${cell.date.day}',
            style: AppStyles.labelLarge.copyWith(
              color: textColor,
              fontWeight:
                  cell.isSelected || cell.isToday ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthsGrid extends StatelessWidget {
  const _MonthsGrid({
    required this.cells,
    required this.onSelectMonth,
  });

  final List<CalendarMonthCell> cells;
  final ValueChanged<int> onSelectMonth;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (row) {
        final rowCells = cells.sublist(row * 3, row * 3 + 3);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppPaddings.xs),
          child: Row(
            children: rowCells
                .map(
                  (cell) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppPaddings.xxs,
                      ),
                      child: _SelectionChipCell(
                        label: cell.label,
                        isSelected: cell.isSelected,
                        isSelectable: cell.isSelectable,
                        onTap: cell.isSelectable
                            ? () => onSelectMonth(cell.month)
                            : null,
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        );
      }),
    );
  }
}

class _YearsGrid extends StatelessWidget {
  const _YearsGrid({
    required this.cells,
    required this.onSelectYear,
  });

  final List<CalendarYearCell> cells;
  final ValueChanged<int> onSelectYear;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (row) {
        final rowCells = cells.sublist(row * 3, row * 3 + 3);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppPaddings.xs),
          child: Row(
            children: rowCells
                .map(
                  (cell) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppPaddings.xxs,
                      ),
                      child: _SelectionChipCell(
                        label: '${cell.year}',
                        isSelected: cell.isSelected,
                        isHighlighted: cell.isCurrentYear,
                        isSelectable: cell.isSelectable,
                        onTap: cell.isSelectable
                            ? () => onSelectYear(cell.year)
                            : null,
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        );
      }),
    );
  }
}

class _SelectionChipCell extends StatelessWidget {
  const _SelectionChipCell({
    required this.label,
    required this.isSelected,
    required this.isSelectable,
    this.isHighlighted = false,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isSelectable;
  final bool isHighlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor;
    final Color textColor;
    final Color borderColor;

    if (isSelected) {
      backgroundColor = AppColors.primary;
      textColor = AppColors.onPrimary;
      borderColor = AppColors.primary;
    } else if (!isSelectable) {
      backgroundColor = AppColors.surfaceElevated;
      textColor = AppColors.textDisabled;
      borderColor = AppColors.border;
    } else if (isHighlighted) {
      backgroundColor = AppColors.surfaceLow;
      textColor = AppColors.textPrimary;
      borderColor = AppColors.borderFocused;
    } else {
      backgroundColor = AppColors.surface;
      textColor = AppColors.textPrimary;
      borderColor = AppColors.border;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: AppPaddings.borderRadiusSm,
      child: Container(
        height: AppPaddings.buttonHeightSmall,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: AppPaddings.borderRadiusSm,
          border: Border.all(
            color: borderColor,
            width: isHighlighted && !isSelected
                ? AppPaddings.borderWidthThick
                : AppPaddings.borderWidth,
          ),
        ),
        child: Text(
          label,
          style: AppStyles.labelMedium.copyWith(
            color: textColor,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
