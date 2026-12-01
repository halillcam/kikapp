import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';

/// Ortak monokrom yüklenme görünümü.
class LoadingView extends StatelessWidget {
  const LoadingView({
    super.key,
    this.message,
    this.isCompact = false,
  });

  final String? message;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final indicator = const SizedBox(
      width: AppPaddings.iconLg,
      height: AppPaddings.iconLg,
      child: CircularProgressIndicator(
        strokeWidth: AppPaddings.borderWidthThick + 0.5,
        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
      ),
    );

    if (isCompact) {
      return Padding(
        padding: AppPaddings.allMd,
        child: Center(child: indicator),
      );
    }

    return Center(
      child: Padding(
        padding: AppPaddings.allXl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            indicator,
            const SizedBox(height: AppPaddings.md),
            Text(
              message ?? AppStrings.loading,
              style: AppStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
