import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../data/models/job_report.dart';

/// İlan şikayet bottom sheet'inin (Ekran 28) state tanımları.
sealed class ReportsState extends Equatable {
  const ReportsState();

  @override
  List<Object?> get props => [];
}

/// Şikayet formu henüz gönderilmemişken başlangıç durumu.
final class ReportsInitial extends ReportsState {
  const ReportsInitial();
}

/// Şikayet kaydı Firestore'a yazılırken yayılır.
final class ReportsSubmitting extends ReportsState {
  const ReportsSubmitting();
}

/// Şikayet başarıyla oluşturulduğunda yayılır.
final class ReportsSuccess extends ReportsState {
  const ReportsSuccess(this.report);

  final JobReport report;

  @override
  List<Object?> get props => [report];
}

/// Doğrulama veya izin/ağ hatasında yayılır.
final class ReportsError extends ReportsState {
  const ReportsError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
