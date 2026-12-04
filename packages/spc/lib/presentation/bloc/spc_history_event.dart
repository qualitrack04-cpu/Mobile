import 'package:equatable/equatable.dart';
import 'package:spc/domain/entities/spc_analysis.dart';

abstract class SpcHistoryEvent extends Equatable {
  const SpcHistoryEvent();

  @override
  List<Object?> get props => [];
}

/// Muat ulang dari halaman 1 dengan filter saat ini.
class LoadAnalysesHistory extends SpcHistoryEvent {
  const LoadAnalysesHistory();
}

/// Muat halaman berikutnya. [retry] true hanya dari tombol "Try again".
class LoadMoreAnalysesHistory extends SpcHistoryEvent {
  final bool retry;

  const LoadMoreAnalysesHistory({this.retry = false});

  @override
  List<Object?> get props => [retry];
}

/// Ganti filter status. Null berarti semua status.
class ChangeHistoryStatus extends SpcHistoryEvent {
  final SpcStatus? status;

  const ChangeHistoryStatus(this.status);

  @override
  List<Object?> get props => [status];
}

/// Ganti filter periode.
class ChangeHistoryPeriod extends SpcHistoryEvent {
  final SpcPeriod period;

  const ChangeHistoryPeriod(this.period);

  @override
  List<Object?> get props => [period];
}