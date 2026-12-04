import 'package:core/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/spc_analysis.dart';
import '../bloc/spc_history_bloc.dart';
import '../bloc/spc_history_event.dart';
import '../bloc/spc_history_state.dart';
import '../bloc/spc_state.dart';
import '../widgets/recent_analysis.dart';
import '../widgets/spc_card.dart';
import '../widgets/spc_section_placeholder.dart';
import 'analysis_detail_page.dart';

/// Daftar seluruh analisis SPC, dengan filter status dan periode.
///
/// Penyaringan dan pagination dilakukan server lewat query parameter di
/// GET /api/spc/history (period, status, pageNumber, pageSize). Halaman
/// berikutnya dimuat otomatis saat pengguna mendekati dasar daftar.
class AnalysesHistoryPage extends StatefulWidget {
  const AnalysesHistoryPage({super.key});

  @override
  State<AnalysesHistoryPage> createState() => _AnalysesHistoryPageState();
}

class _AnalysesHistoryPageState extends State<AnalysesHistoryPage> {
  late final SpcHistoryBloc _bloc;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _bloc = GetIt.I<SpcHistoryBloc>();
    _bloc.add(const LoadAnalysesHistory());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _bloc.close();
    super.dispose();
  }

  /// Muat halaman berikutnya saat mendekati dasar daftar. Bloc yang
  /// menjaga agar tidak ada request ganda.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 400) {
      _bloc.add(const LoadMoreAnalysesHistory());
    }
  }

  void _onOpenAnalysis(SpcAnalysisSummary analysis) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AnalysisDetailPage(analysisId: analysis.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SpcHistoryBloc>.value(
      value: _bloc,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          centerTitle: false,
          iconTheme: const IconThemeData(color: AppColors.primary),
          title: Text(
            'Analyses History',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        body: BlocBuilder<SpcHistoryBloc, SpcHistoryState>(
          builder: (context, state) {
            // Kalau halaman pertama belum memenuhi layar, tidak ada scroll
            // yang memicu load-more, jadi dicek setelah frame.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _onScroll();
            });

            return RefreshIndicator(
              onRefresh: () async {
                _bloc.add(const LoadAnalysesHistory());
              },
              child: ListView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                children: [
                  _buildFilterBar(state),
                  const SizedBox(height: 16),
                  ..._buildItems(state),
                  _buildFooter(state),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildItems(SpcHistoryState state) {
    if (state.isLoading) {
      return const [SpcSectionPlaceholder.loading()];
    }

    if (state.status == SectionStatus.failure) {
      return [
        SpcSectionPlaceholder.message(
          message: state.errorMessage ?? 'Failed to load analysis history.',
          icon: Icons.cloud_off_outlined,
          onRetry: () => _bloc.add(const LoadAnalysesHistory()),
        ),
      ];
    }

    if (state.analyses.isEmpty) {
      return const [
        SpcSectionPlaceholder.message(
          message: 'No analysis match these filters.',
          icon: Icons.filter_alt_off_outlined,
        ),
      ];
    }

    return [
      for (final analysis in state.analyses)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SpcAnalysisTile(
            analysis: analysis,
            onTap: () => _onOpenAnalysis(analysis),
          ),
        ),
    ];
  }

  /// Bagian bawah daftar: spinner load-more, tombol coba lagi, atau
  /// keterangan bahwa semua data sudah dimuat.
  Widget _buildFooter(SpcHistoryState state) {
    if (state.status != SectionStatus.success || state.analyses.isEmpty) {
      return const SizedBox.shrink();
    }

    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (state.loadMoreError != null) {
      return SpcSectionPlaceholder.message(
        message: state.loadMoreError!,
        icon: Icons.cloud_off_outlined,
        onRetry: () => _bloc.add(const LoadMoreAnalysesHistory(retry: true)),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildFilterBar(SpcHistoryState state) {
    return SpcCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _FilterDropdown<SpcStatus?>(
              label: 'Analysis Status',
              icon: Icons.filter_alt_outlined,
              value: state.statusFilter,
              displayText: state.statusFilter?.shortLabel ?? 'All status',
              options: <SpcStatus?>[null, ...SpcStatus.values],
              optionLabel: (status) => status?.shortLabel ?? 'All status',
              onChanged: (value) => _bloc.add(ChangeHistoryStatus(value)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _FilterDropdown<SpcPeriod>(
              label: 'Period',
              icon: Icons.calendar_today_outlined,
              value: state.period,
              displayText: state.period.label,
              options: SpcPeriod.values,
              optionLabel: (period) => period.label,
              onChanged: (value) => _bloc.add(ChangeHistoryPeriod(value)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dropdown filter dengan label di atas kotaknya.
///
/// Opsi dibungkus index (int) karena PopupMenuButton tidak memanggil
/// onSelected untuk value null, sehingga "All status" (null) tidak bisa dipilih.
class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.icon,
    required this.value,
    required this.displayText,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final T value;
  final String displayText;
  final List<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final selectedIndex = options.indexOf(value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
        ),
        const SizedBox(height: 6),
        PopupMenuButton<int>(
          initialValue: selectedIndex < 0 ? null : selectedIndex,
          offset: const Offset(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          onSelected: (index) => onChanged(options[index]),
          itemBuilder: (context) => [
            for (var i = 0; i < options.length; i++)
              PopupMenuItem<int>(
                value: i,
                child: Text(
                  optionLabel(options[i]),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(icon, size: 15, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    displayText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}