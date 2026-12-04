import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spc/domain/usecases/get_analyses_history.dart';
import 'package:spc/presentation/bloc/spc_history_event.dart';
import 'package:spc/presentation/bloc/spc_history_state.dart';
import 'package:spc/presentation/bloc/spc_state.dart';

class SpcHistoryBloc extends Bloc<SpcHistoryEvent, SpcHistoryState> {
  final GetAnalysesHistory getAnalysesHistory;

  static const int pageSize = 20;

  /// Naik setiap reload. Respons dari generasi lama dibuang, karena handler
  /// bloc berjalan bersamaan (bukan antre).
  int _generation = 0;

  SpcHistoryBloc({required this.getAnalysesHistory})
    : super(const SpcHistoryState()) {
    on<LoadAnalysesHistory>(_onLoad);
    on<LoadMoreAnalysesHistory>(_onLoadMore);
    on<ChangeHistoryStatus>(_onChangeStatus);
    on<ChangeHistoryPeriod>(_onChangePeriod);
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> _onLoad(
    LoadAnalysesHistory event,
    Emitter<SpcHistoryState> emit,
  ) async {
    final generation = ++_generation;
    emit(
      state.copyWith(
        status: SectionStatus.loading,
        clearError: true,
        isLoadingMore: false,
        clearLoadMoreError: true,
      ),
    );
    try {
      final result = await getAnalysesHistory(
        period: state.period,
        status: state.statusFilter,
        page: 1,
        size: pageSize,
      );
      if (generation != _generation) return;
      emit(
        state.copyWith(
          status: SectionStatus.success,
          analyses: result.items,
          page: 1,
          totalCount: result.totalCount,
          hasMore: result.hasMore,
        ),
      );
    } catch (e) {
      if (generation != _generation) return;
      emit(
        state.copyWith(status: SectionStatus.failure, errorMessage: _message(e)),
      );
    }
  }

  Future<void> _onLoadMore(
    LoadMoreAnalysesHistory event,
    Emitter<SpcHistoryState> emit,
  ) async {
    if (state.status != SectionStatus.success ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }
    // Setelah gagal, scroll tidak boleh memicu ulang otomatis.
    if (state.loadMoreError != null && !event.retry) return;

    final generation = _generation;
    final nextPage = state.page + 1;
    emit(state.copyWith(isLoadingMore: true, clearLoadMoreError: true));
    try {
      final result = await getAnalysesHistory(
        period: state.period,
        status: state.statusFilter,
        page: nextPage,
        size: pageSize,
      );
      if (generation != _generation) return;

      // Offset pagination bisa bergeser kalau data berubah: buang duplikat.
      final seen = state.analyses.map((a) => a.id).toSet();
      final fresh = result.items.where((a) => !seen.contains(a.id));
      emit(
        state.copyWith(
          analyses: [...state.analyses, ...fresh],
          page: nextPage,
          totalCount: result.totalCount,
          hasMore: result.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      if (generation != _generation) return;
      emit(state.copyWith(isLoadingMore: false, loadMoreError: _message(e)));
    }
  }

  Future<void> _onChangeStatus(
    ChangeHistoryStatus event,
    Emitter<SpcHistoryState> emit,
  ) async {
    emit(
      state.copyWith(
        statusFilter: event.status,
        clearStatusFilter: event.status == null, // null = All status
      ),
    );
    await _onLoad(const LoadAnalysesHistory(), emit);
  }

  Future<void> _onChangePeriod(
    ChangeHistoryPeriod event,
    Emitter<SpcHistoryState> emit,
  ) async {
    emit(state.copyWith(period: event.period));
    await _onLoad(const LoadAnalysesHistory(), emit);
  }
}