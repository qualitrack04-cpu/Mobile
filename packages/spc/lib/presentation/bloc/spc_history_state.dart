import 'package:equatable/equatable.dart';
import 'package:spc/domain/entities/spc_analysis.dart';
import 'package:spc/presentation/bloc/spc_state.dart';

class SpcHistoryState extends Equatable {
  final SectionStatus status;
  final List<SpcAnalysisSummary> analyses;
  final String? errorMessage;

  final SpcPeriod period;
  final SpcStatus? statusFilter;

  /// Halaman terakhir yang sudah dimuat (0 = belum ada).
  final int page;
  final int totalCount;
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreError;

  const SpcHistoryState({
    this.status = SectionStatus.initial,
    this.analyses = const [],
    this.errorMessage,
    this.period = SpcPeriod.allTime,
    this.statusFilter,
    this.page = 0,
    this.totalCount = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  bool get isLoading =>
      status == SectionStatus.initial || status == SectionStatus.loading;

  SpcHistoryState copyWith({
    SectionStatus? status,
    List<SpcAnalysisSummary>? analyses,
    String? errorMessage,
    bool clearError = false,
    SpcPeriod? period,
    SpcStatus? statusFilter,
    bool clearStatusFilter = false,
    int? page,
    int? totalCount,
    bool? hasMore,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return SpcHistoryState(
      status: status ?? this.status,
      analyses: analyses ?? this.analyses,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      period: period ?? this.period,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      page: page ?? this.page,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }

  @override
  List<Object?> get props => [
        status,
        analyses,
        errorMessage,
        period,
        statusFilter,
        page,
        totalCount,
        hasMore,
        isLoadingMore,
        loadMoreError,
      ];
}