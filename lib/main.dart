import 'package:flutter/material.dart';

import 'core/config/app_env.dart';
import 'core/config/firebase_config.dart';
import 'core/constants/paddings.dart';
import 'core/constants/strings.dart';
import 'core/constants/styles.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/date_formatter.dart';

/// KİK App giriş noktası (Faz 1 temel başlatma iskeleti).
///
/// Ortam değişkenlerini yükler, Türkçe tarih biçimlendirmesini başlatır ve
/// Firebase bağlantısını [FirebaseConfig] üzerinden kurar.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppEnv.load();
  await AppDateFormatter.init();

  try {
    await FirebaseConfig.initialize();
  } catch (error) {
    // Yerel emülatör / Firebase config dosyası henüz eklenmemişse uygulama
    // geliştirme aşamasında çökmeden açılır; Faz 2'de hata yönlendirmesi bağlanır.
    debugPrint('Firebase başlatılamadı: $error');
  }

  runApp(const KikApp());
}

class KikApp extends StatelessWidget {
  const KikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _FoundationHome(),
    );
  }
}

class _FoundationHome extends StatelessWidget {
  const _FoundationHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: AppPaddings.screen,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.foundationPlaceholderTitle,
                  style: AppStyles.display,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppPaddings.xs),
                Text(
                  AppStrings.foundationPlaceholderSubtitle,
                  style: AppStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
