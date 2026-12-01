import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/styles.dart';

/// KİK App tema yapılandırması.
/// v1 yalnızca siyah-beyaz-gri tek tema sunar (açık/koyu mod v2).
abstract final class AppTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      error: AppColors.error,
      onError: AppColors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.surfaceVariant,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.divider,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: TextTheme(
        displaySmall: AppStyles.display,
        headlineSmall: AppStyles.headline,
        titleLarge: AppStyles.titleLarge,
        titleMedium: AppStyles.titleMedium,
        titleSmall: AppStyles.titleSmall,
        bodyLarge: AppStyles.bodyLarge,
        bodyMedium: AppStyles.bodyMedium,
        bodySmall: AppStyles.bodySmall,
        labelLarge: AppStyles.labelLarge,
        labelMedium: AppStyles.labelMedium,
        labelSmall: AppStyles.labelSmall,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppStyles.titleLarge,
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
          size: AppPaddings.iconMd,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.gray200,
          disabledForegroundColor: AppColors.textDisabled,
          minimumSize: const Size(double.infinity, AppPaddings.buttonHeight),
          padding: AppPaddings.button,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: AppPaddings.borderRadiusMd,
          ),
          textStyle: AppStyles.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textDisabled,
          minimumSize: const Size(double.infinity, AppPaddings.buttonHeight),
          padding: AppPaddings.button,
          side: const BorderSide(
            color: AppColors.borderStrong,
            width: AppPaddings.borderWidth,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppPaddings.borderRadiusMd,
          ),
          textStyle: AppStyles.buttonOutlined,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          textStyle: AppStyles.labelLarge,
          padding: AppPaddings.buttonSmall,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: AppPaddings.input,
        hintStyle: AppStyles.bodyMedium.copyWith(color: AppColors.textMuted),
        labelStyle: AppStyles.bodyMedium.copyWith(
          color: AppColors.textSecondary,
        ),
        errorStyle: AppStyles.error,
        border: const OutlineInputBorder(
          borderRadius: AppPaddings.borderRadiusMd,
          borderSide: BorderSide(
            color: AppColors.border,
            width: AppPaddings.borderWidth,
          ),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppPaddings.borderRadiusMd,
          borderSide: BorderSide(
            color: AppColors.border,
            width: AppPaddings.borderWidth,
          ),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppPaddings.borderRadiusMd,
          borderSide: BorderSide(
            color: AppColors.borderFocused,
            width: AppPaddings.borderWidthThick,
          ),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppPaddings.borderRadiusMd,
          borderSide: BorderSide(
            color: AppColors.error,
            width: AppPaddings.borderWidth,
          ),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppPaddings.borderRadiusMd,
          borderSide: BorderSide(
            color: AppColors.error,
            width: AppPaddings.borderWidthThick,
          ),
        ),
        disabledBorder: const OutlineInputBorder(
          borderRadius: AppPaddings.borderRadiusMd,
          borderSide: BorderSide(
            color: AppColors.border,
            width: AppPaddings.borderWidth,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppPaddings.borderRadiusLg,
          side: BorderSide(
            color: AppColors.border,
            width: AppPaddings.borderWidth,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceVariant,
        selectedColor: AppColors.primary,
        disabledColor: AppColors.gray100,
        labelStyle: AppStyles.labelMedium.copyWith(
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: AppStyles.labelMedium.copyWith(
          color: AppColors.onPrimary,
        ),
        padding: AppPaddings.chip,
        shape: const RoundedRectangleBorder(
          borderRadius: AppPaddings.borderRadiusFull,
          side: BorderSide(color: AppColors.border),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.background,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.gray400,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: AppStyles.labelSmall.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: AppStyles.labelSmall.copyWith(
          color: AppColors.gray400,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primary,
        labelStyle: AppStyles.labelLarge,
        unselectedLabelStyle: AppStyles.bodyMedium,
        dividerColor: AppColors.divider,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppPaddings.borderRadiusLg,
        ),
        titleTextStyle: AppStyles.titleMedium,
        contentTextStyle: AppStyles.bodyMedium.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppPaddings.bottomSheetRadius,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: AppPaddings.dividerThickness,
        space: AppPaddings.dividerThickness,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.gray900,
        contentTextStyle: AppStyles.bodyMedium.copyWith(color: AppColors.white),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: AppPaddings.borderRadiusMd,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.white;
        }),
        checkColor: WidgetStateProperty.all(AppColors.white),
        side: const BorderSide(
          color: AppColors.borderStrong,
          width: AppPaddings.borderWidthThick,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppPaddings.borderRadiusXs,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(AppColors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.gray300;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}
