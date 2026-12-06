import 'package:audit/domain/entities/audit_entity.dart';
import 'package:audit/presentation/bloc/audit_bloc.dart';
import 'package:audit/presentation/pages/audit_checklist_page.dart';
import 'package:auth/presentation/pages/profile_page.dart';
import 'package:core/app_colors.dart';
import 'package:core_services/core_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:spc/spc.dart';

import '../../domain/entities/upcoming_audit_item.dart';
import '../viewmodels/dashboard_view_model.dart';
import '../widgets/audit_report_list.dart';
import '../widgets/audit_summary_grid.dart';
import '../widgets/compliance_score_card.dart';
import '../widgets/dashboard_app_bar.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/quality_trend_card.dart';
import '../widgets/upcoming_audits_card.dart';
import 'audit_report_page.dart';
import '../widgets/audit_calendar_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    this.onOpenAuditPlan,
    this.onOpenCapa,
    this.isActive = true,
  });

  final VoidCallback? onOpenAuditPlan;

  /// Dipanggil saat card CAPA di Summary Card ditekan.
  final VoidCallback? onOpenCapa;

  /// True saat tab Dashboard sedang terlihat. Dipakai untuk memuat ulang
  /// departemen dan warnanya setiap tab ini dibuka lagi.
  final bool isActive;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  late final DashboardViewModel _viewModel;
  final ReportPdfService _pdfService = GetIt.I<ReportPdfService>();

  bool _isOpeningAuditChecklist = false;
  bool _showCalendar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel = DashboardViewModel(
      service: GetIt.I<DashboardService>(),
      departmentService: GetIt.I<DepartmentService>(),
      systemConfigService: GetIt.I<SystemConfigService>(),
    );
    _viewModel.loadUser();
    _viewModel.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    super.dispose();
  }

  /// App kembali dari background (mis. setelah warna diubah di web).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _viewModel.refreshConfig();
    }
  }

  /// Tab Dashboard dibuka lagi dari tab lain.
  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _viewModel.refreshConfig();
    }
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilePage()),
    );
    if (!mounted) return;
    _viewModel.loadUser();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: DashboardAppBar(
            photoPath: _viewModel.photoPath,
            onProfileTap: _openProfile,
          ),
          body: RefreshIndicator(
            onRefresh: _viewModel.load,
            child: _buildBody(),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    return Skeletonizer(
      enabled: _viewModel.isLoading,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          DashboardHeader(userName: _viewModel.userName),
          const SizedBox(height: 24),
          QualityTrendCard(
            trend: _viewModel.trend,
            periods: DashboardViewModel.trendPeriods,
            selectedPeriod: _viewModel.trendPeriod,
            onPeriodChanged: _viewModel.changeTrendPeriod,
          ),
          const SizedBox(height: 24),
          _buildScheduleHeader(),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child:
                _showCalendar
                    ? AuditCalendarCard(
                      key: const ValueKey('calendar'),
                      month: _viewModel.calendarMonth,
                      schedule: _viewModel.calendarSchedule,
                      onMonthChanged: _viewModel.changeCalendarMonth,
                      onAuditTap: _openAuditChecklist,
                    )
                    : UpcomingAuditsCard(
                      key: const ValueKey('list'),
                      audits: UpcomingAuditItem.fromSchedule(
                        _viewModel.schedule,
                      ),
                      onAuditTap: _openAuditChecklist,
                      onViewAll: widget.onOpenAuditPlan,
                    ),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('COMPLIANCE SCORE'),
          const SizedBox(height: 12),
          ComplianceScoreCard(scoreResponse: _viewModel.score),
          const SizedBox(height: 24),
          _buildSectionTitle('SUMMARY CARD'),
          const SizedBox(height: 12),
          AuditSummaryGrid(
            summary: _viewModel.summary,
            onActiveAuditTap: widget.onOpenAuditPlan,
            onCapaTap: widget.onOpenCapa,
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('SPC ANALYSIS'),
          const SizedBox(height: 12),
          SpcDashboardCard(refreshToken: _viewModel.spcRefreshToken),
          const SizedBox(height: 24),
          _buildSectionTitle('AUDIT REPORT'),
          const SizedBox(height: 12),
          AuditReportList(
            reports: _viewModel.reports,
            onView: (r) => _viewPdf(r.sessionId, r.fileTitle),
            onDownload: (r) => _downloadAndSavePdf(r.sessionId, r.fileTitle),
            onViewAll:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AuditReportPage()),
                ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
        letterSpacing: 1.2,
      ),
    );
  }

  /// Judul "AUDIT SCHEDULE" + tombol switch List / Calendar.
  Widget _buildScheduleHeader() {
    return Row(
      children: [
        Expanded(child: _buildSectionTitle('AUDIT SCHEDULE')),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.filterBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _viewToggle(
                icon: Icons.view_list_rounded,
                tooltip: 'Audit list',
                selected: !_showCalendar,
                onTap: () => setState(() => _showCalendar = false),
              ),
              _viewToggle(
                icon: Icons.calendar_month_rounded,
                tooltip: 'Calendar',
                selected: _showCalendar,
                onTap: () => setState(() => _showCalendar = true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _viewToggle({
    required IconData icon,
    required String tooltip,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 34,
          height: 28,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 17,
            color: selected ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Future<void> _openAuditChecklist(UpcomingAuditItem item) async {
    if (_isOpeningAuditChecklist) return;

    _isOpeningAuditChecklist = true;
    try {
      final selectedAudit = AuditEntity(
        id: item.scheduleId,
        scheduleId: item.scheduleId,
        title: item.title,
        auditorName: item.auditorName,
        isoTemplates: item.standard.isEmpty ? [] : [item.standard],
        department: item.rawDepartment,
        date: item.date,
        description: '',
        isPriority: false,
        isFinished: false,
      );

      final role = _viewModel.role;
      final isAssignedAuditor =
          selectedAudit.auditorName.trim() == _viewModel.userName.trim();
      final hasAccess =
          role == UserRole.qualityManager ||
          (role.canRunChecklist && isAssignedAuditor);

      if (!hasAccess) {
        _showAuditAccessNotice(
          'You cannot open this checklist because it is not your assigned task.',
        );
        return;
      }

      if (!mounted) return;
      final auditBloc = GetIt.instance<AuditBloc>();

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => BlocProvider.value(
                value: auditBloc,
                child: AuditChecklistPage(audit: selectedAudit),
              ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to open audit: $e')));
    } finally {
      _isOpeningAuditChecklist = false;
    }
  }

  void _showAuditAccessNotice(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(12),
          duration: const Duration(seconds: 4),
        ),
      );
  }

  // ------------------------------------------------------------------ PDF

  /// Buka PDF di pembaca PDF perangkat (tanpa simpan ke Download).
  Future<void> _viewPdf(String sessionId, String planTitle) async {
    _showLoadingDialog();
    try {
      final file = await _pdfService.saveForViewing(
        sessionId: sessionId,
        title: planTitle,
      );
      if (!mounted) return;
      Navigator.pop(context);
      await _pdfService.open(file);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showErrorSnackBar('Failed to open PDF', e);
    }
  }

  /// Unduh PDF ke folder Download, lalu tampilkan snackbar sukses.
  Future<void> _downloadAndSavePdf(String sessionId, String planTitle) async {
    _showLoadingDialog();
    try {
      await _pdfService.download(sessionId: sessionId, title: planTitle);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Audit report successfully saved to Downloads folder',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showErrorSnackBar('Failed to download PDF', e);
    }
  }

  void _showLoadingDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _showErrorSnackBar(String prefix, Object error) {
    final message = error.toString().replaceFirst('Exception: ', '');
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$prefix: $message')));
  }
}
