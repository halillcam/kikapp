import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// KİK App Türkçe tarih ve saat biçimlendirme yardımcıları.
abstract final class AppDateFormatter {
  static const String locale = 'tr_TR';
  static bool _isInitialized = false;

  /// Uygulama açılışında `tr_TR` tarih sembollerini yükler.
  static Future<void> init() async {
    if (_isInitialized) return;
    await initializeDateFormatting(locale);
    _isInitialized = true;
  }

  /// `29.11.2026`
  static String formatDate(DateTime date) {
    return DateFormat('dd.MM.yyyy', _activeLocale).format(date.toLocal());
  }

  /// `29 Kasım 2026`
  static String formatDateLong(DateTime date) {
    return DateFormat('d MMMM yyyy', _activeLocale).format(date.toLocal());
  }

  /// `29.11.2026 15:30`
  static String formatDateTime(DateTime date) {
    return DateFormat('dd.MM.yyyy HH:mm', _activeLocale).format(date.toLocal());
  }

  /// `15:30`
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm', _activeLocale).format(date.toLocal());
  }

  /// `campaignQuota/{uid}_{yyyyMM}` doküman anahtarı için UTC ay anahtarı üretir.
  /// Firestore Security Rules tarafındaki `request.time` (UTC) ile uyumludur.
  static String formatUtcMonthKey(DateTime date) {
    final utc = date.toUtc();
    final month = utc.month.toString().padLeft(2, '0');
    return '${utc.year}$month';
  }

  /// Kampanya kartı son gün etiketi: `Son gün: 29.11.2026`
  static String formatCampaignEndDate(DateTime endDate) {
    return 'Son gün: ${formatDate(endDate)}';
  }

  /// Bitiş tarihine kalan gün sayısı (geçmişse 0 döner).
  static int remainingDays(DateTime endDate, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = endDate.difference(reference);
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  /// Göreli zaman metni (`Az önce`, `5 dk önce`, `2 saat önce`, `Dün`, `dd.MM.yyyy`).
  static String formatRelative(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(date);

    if (diff.isNegative || diff.inMinutes < 1) {
      return 'Az önce';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} dk önce';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} saat önce';
    }
    if (diff.inDays == 1) {
      return 'Dün';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} gün önce';
    }
    return formatDate(date);
  }

  static String? get _activeLocale => _isInitialized ? locale : null;
}
