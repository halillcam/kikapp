import 'package:flutter/material.dart';

import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/profile/presentation/widgets/change_password_dialog.dart';
import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';
import 'profile_card.dart';

/// İş Arayan Profil (Ekran 15) ve İş Veren Hesap (Ekran 26) ekranlarında
/// ortak kullanılan "Hesap Güvenliği" kartı.
///
/// Şifre değiştirme diyaloğunu ve "Şifremi Unuttum" sayfasını açar.
class AccountSecurityCard extends StatelessWidget {
  const AccountSecurityCard({
    super.key,
    required this.email,
  });

  final String email;

  Future<void> _openChangePassword(BuildContext context) async {
    final updated = await ChangePasswordDialog.show(context);
    if (updated && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.passwordUpdatedSuccess)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      title: AppStrings.accountSecurityCardTitle,
      padding: AppPaddings.zero,
      child: Column(
        children: [
          _SecurityActionRow(
            icon: Icons.lock_outline,
            label: AppStrings.changePassword,
            onTap: () => _openChangePassword(context),
          ),
          const Divider(
            indent: AppPaddings.md,
            endIndent: AppPaddings.md,
          ),
          _SecurityActionRow(
            icon: Icons.help_outline,
            label: AppStrings.forgotPasswordTitle,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ForgotPasswordPage(initialEmail: email),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SecurityActionRow extends StatelessWidget {
  const _SecurityActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppPaddings.borderRadiusLg,
      child: Padding(
        padding: AppPaddings.card,
        child: Row(
          children: [
            Icon(
              icon,
              size: AppPaddings.iconMd,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: AppPaddings.sm),
            Expanded(
              child: Text(label, style: AppStyles.bodyMedium),
            ),
            const Icon(
              Icons.chevron_right,
              size: AppPaddings.iconSm,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
