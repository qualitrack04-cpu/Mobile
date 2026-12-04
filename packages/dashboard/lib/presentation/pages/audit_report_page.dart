import 'package:core/core.dart';
import 'package:core_services/core_services.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../widgets/audit_report_row.dart';

/// Halaman daftar seluruh laporan audit yang sudah selesai.
///
/// Data dari GET /api/AuditReport (lewat [DashboardService]). Pencarian dan
/// filter departemen dilakukan di sisi mobile. Tampilan tiap baris memakai
/// [AuditReportRow] yang sama dengan kartu "Latest Report" di dashboard.
class AuditReportPage extends StatefulWidget {
  const AuditReportPage({super.key});

  @override
  State<AuditReportPage> createState() => _AuditReportPageState();
}

class _AuditReportPageState extends State<AuditReportPage> {
  List<String> get _filters => ['All', ...DepartmentStyle.standard];

  final DashboardService _service = GetIt.I<DashboardService>();
  final ReportPdfService _pdfService = GetIt.I<ReportPdfService>();
  final _searchController = TextEditingController();

  List<CompletedAuditReport> _reports = [];
  bool _isLoading = true;
  String? _error;

  String _selectedFilter = 'All';
  String _query = '';

    // Pagination
  static const int _pageSize = 20;
  final _scrollController = ScrollController();
  int _page = 0;
  bool _hasMore = false;
  bool _isLoadingMore = false;
  String? _loadMoreError;
  int _generation = 0; // untuk membuang respons lama saat reload

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
        _scrollController.addListener(() {
      if (_scrollController.hasClients &&
          _scrollController.position.extentAfter < 400) {
        _loadMore();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
        _scrollController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- data

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _isLoading = true;
      _error = null;
      _isLoadingMore = false;
      _loadMoreError = null;
    });
    try {
      final result = await _service.getCompletedReportsPage(
        page: 1,
        size: _pageSize,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _reports =
            result.items.where((r) => r.sessionId.isNotEmpty).toList();
        _page = 1;
        _hasMore = result.hasMore;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = 'Failed to load audit reports.';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore({bool retry = false}) async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;
    // Setelah gagal, scroll tidak memicu ulang otomatis.
    if (_loadMoreError != null && !retry) return;

    final generation = _generation;
    setState(() {
      _isLoadingMore = true;
      _loadMoreError = null;
    });
    try {
      final result = await _service.getCompletedReportsPage(
        page: _page + 1,
        size: _pageSize,
      );
      if (!mounted || generation != _generation) return;

      // Buang duplikat kalau data di server bergeser.
      final seen = _reports.map((r) => r.sessionId).toSet();
      final fresh = result.items
          .where((r) => r.sessionId.isNotEmpty && !seen.contains(r.sessionId));
      setState(() {
        _reports = [..._reports, ...fresh];
        _page++;
        _hasMore = result.hasMore;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _isLoadingMore = false;
        _loadMoreError = 'Failed to load more reports.';
      });
    }
  }

  List<CompletedAuditReport> get _visibleReports {
    return _reports.where((report) {
      final dept = DepartmentStyle.normalize(report.department);

      if (_selectedFilter != 'All' && dept != _selectedFilter) return false;

  // pencarian mencakup departemen, standard, dan auditor
      if (_query.isNotEmpty) {
        final haystack =
            '$dept ${report.planTitle} ${report.standard} ${report.auditorName}'
                .toLowerCase();
        if (!haystack.contains(_query)) return false;
      }
      return true;
    }).toList();
  }

  // ----------------------------------------------------------------- pdf

  /// Tampilkan loading selama [action] berjalan. Kalau gagal, tampilkan
  /// snackbar dan kembalikan null.
  Future<T?> _runWithLoading<T>(
    Future<T> Function() action, {
    required String errorPrefix,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      return await action();
    } catch (e) {
      _showSnack(
        '$errorPrefix: ${e.toString().replaceFirst('Exception: ', '')}',
        isError: true,
      );
      return null;
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  /// Buka PDF di pembaca PDF perangkat (tanpa simpan ke Download).
  Future<void> _viewPdf(CompletedAuditReport report) async {
    final file = await _runWithLoading(
      () => _pdfService.saveForViewing(
        sessionId: report.sessionId,
                title: report.fileTitle,
      ),
      errorPrefix: 'Failed to open PDF',
    );
    if (file != null) await _pdfService.open(file);
  }

  /// Unduh PDF ke folder Download, lalu tampilkan snackbar sukses.
  Future<void> _downloadPdf(CompletedAuditReport report) async {
    final done = await _runWithLoading<bool>(() async {
      await _pdfService.download(
        sessionId: report.sessionId,
        title: report.fileTitle,
      );
      return true;
    }, errorPrefix: 'Failed to download PDF');

    if (done == true) {
      _showSnack('Audit report successfully saved to Downloads folder');
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.danger : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(12),
        ),
      );
  }

  // ------------------------------------------------------------------ ui

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2F7),
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2F5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.arrow_back,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Text(
              'Audit Report',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: _buildSearchBar(),
          ),
          const SizedBox(height: 12),
          _buildFilterChips(),
          const SizedBox(height: 14),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.inter(fontSize: 14, color: AppColors.primary),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search report',
          hintStyle: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textDisabled,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 22,
            color: AppColors.textSecondary,
          ),
          suffixIcon:
              _query.isEmpty
                  ? null
                  : IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    color: AppColors.textMuted,
                    onPressed: _searchController.clear,
                  ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final label = _filters[index];
          final selected = label == _selectedFilter;

          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? AppColors.action : AppColors.border,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.action : AppColors.textMuted,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return _buildMessage(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        onRetry: _load,
      );
    }

    if (_isLoading) {
      return Skeletonizer(
        enabled: true,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          itemCount: 6,
          itemBuilder:
              (context, index) => _RowCard(
                child: AuditReportRow(
                  report: CompletedAuditReport(
                    sessionId: '',
                    department: 'Production',
                    planTitle: 'Loading audit plan title',
                  ),
                  onView: () {},
                  onDownload: () {},
                ),
              ),
        ),
      );
    }

    final reports = _visibleReports;

    if (reports.isEmpty) {
      return _buildMessage(
        icon: Icons.description_outlined,
        message:
            _reports.isEmpty
                ? 'No completed audit reports yet.'
                : 'No report matches your search.',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        itemCount: reports.length + 1, // +1 untuk footer
        itemBuilder: (context, index) {
          if (index < reports.length) {
            final report = reports[index];
            return _RowCard(
              child: AuditReportRow(
                report: report,
                onView: () => _viewPdf(report),
                onDownload: () => _downloadPdf(report),
              ),
            );
          }

          // Footer: spinner, tombol coba lagi, atau kosong
          if (_isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            );
          }
          if (_loadMoreError != null) {
            return TextButton(
              onPressed: () => _loadMore(retry: true),
              child: Text(_loadMoreError!),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String message,
    VoidCallback? onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textDisabled),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: Text(
                  'Try again',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    color: AppColors.action,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pembungkus kartu putih untuk satu [AuditReportRow].
///
/// Di dashboard, row-nya dipisah garis di dalam satu kartu. Di halaman ini
/// tiap row jadi kartu sendiri, sesuai desain.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
