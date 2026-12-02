import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:core/app_colors.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:core_services/core_services.dart';

import '../../domain/entities/audit_entity.dart';
import '../bloc/audit_bloc.dart';
import '../bloc/audit_event.dart';
import '../bloc/audit_state.dart';
import '../widgets/audit_card.dart';
import '../widgets/audit_filter.dart';
import 'audit_form_page.dart';
import 'audit_checklist_page.dart';

class AuditListPage extends StatelessWidget {
  const AuditListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: GetIt.instance<AuditBloc>()..add(const LoadAudits()),
      child: const _AuditListView(),
    );
  }
}

class _AuditListView extends StatefulWidget {
  const _AuditListView();

  @override
  State<_AuditListView> createState() => _AuditListViewState();
}

class _AuditListViewState extends State<_AuditListView> {
  bool _isPrioritySelected = false;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _loadUserRole();
  }

  UserRole _role = UserRole.unknown;
  String _userName = '';

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _role = UserRole.fromApi(prefs.getString('user_role'));
        _userName = prefs.getString('user_name') ?? '';
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ✅ FIX: Simpan list audit terakhir supaya tidak hilang saat state transisi
  // (AuditLoading, AuditDeleted, AuditCreated, dll tidak menghapus list)
  List<AuditEntity> _lastAudits = [];
  bool _isFirstLoad = true;

  /// Urutan (berlaku untuk tab All maupun Priority):
  /// 1. Belum selesai, overdue paling atas (yang paling lama terlambat di atas).
  /// 2. Belum selesai dan belum lewat, tanggal terdekat dulu.
  /// 3. Sudah selesai paling bawah; yang baru selesai berada di paling bawah.
  List<AuditEntity> _applyFilter(
    List<AuditEntity> audits, {
    required bool priorityOnly,
  }) {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    bool isOverdue(AuditEntity e) =>
        !e.isFinished && e.date.isBefore(todayDate);

    final visibleAudits =
        audits.where((e) {
          if (!e.isFinished) return true;
          if (e.completedAt == null) return true;
          return now.difference(e.completedAt!).inHours <= 24;
        }).toList();

    final filtered =
        priorityOnly
            ? visibleAudits.where((e) => e.isPriority || isOverdue(e)).toList()
            : List<AuditEntity>.from(visibleAudits);

    filtered.sort((a, b) {
      // 1. Belum selesai di atas, selesai di bawah
      if (a.isFinished != b.isFinished) return a.isFinished ? 1 : -1;

      // 2. Sudah selesai: yang baru selesai paling bawah.
      //    Kalau completedAt kosong, pakai tanggal audit sebagai cadangan.
      if (a.isFinished && b.isFinished) {
        final aTime = a.completedAt ?? a.date;
        final bTime = b.completedAt ?? b.date;
        final byTime = aTime.compareTo(bTime);
        return byTime != 0 ? byTime : a.title.compareTo(b.title);
      }

      // 3. Belum selesai: overdue paling atas
      final aOverdue = isOverdue(a);
      final bOverdue = isOverdue(b);
      if (aOverdue != bOverdue) return aOverdue ? -1 : 1;

      // 4. Tanggal terdekat dulu, judul sebagai pemutus seri
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.title.compareTo(b.title);
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final fabSize = (screenWidth * 0.18).clamp(64.0, 88.0);

    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          'Audit Plan',
          style: GoogleFonts.inter(
            fontSize: (screenWidth * 0.06).clamp(20.0, 24.0),
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),

      body: Column(
        children: [
          AuditFilter(
            pageController: _pageController,
            onChanged: (value) {
              setState(() => _isPrioritySelected = value);
              _pageController.animateToPage(
                value ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _isPrioritySelected = index == 1);
              },
              children: [
                _buildBody(isPriority: false),
                _buildBody(isPriority: true),
              ],
            ),
          ),
        ],
      ),

      floatingActionButton:
          !_role.canCreateAudit
              ? null
              : SizedBox(
                width: fabSize,
                height: fabSize,
                child: FloatingActionButton(
                  backgroundColor: AppColors.primaryLight,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(fabSize * 0.25),
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => BlocProvider.value(
                              value: context.read<AuditBloc>(),
                              child: const AuditFormPage(),
                            ),
                      ),
                    );
                  },
                  child: Icon(
                    Icons.add,
                    size: fabSize * 0.45,
                    color: Colors.white,
                  ),
                ),
              ),
    );
  }

  Widget _buildBody({required bool isPriority}) {
    return BlocConsumer<AuditBloc, AuditState>(
      listener: (context, state) {
        if (state is AuditError) {
          _isFirstLoad = false;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(state.message)),
                  ],
                ),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.all(12),
              ),
            );
        }

        if (state is AuditDeleted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Text('Audit successfully deleted'),
                  ],
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.all(12),
                duration: const Duration(seconds: 2),
              ),
            );
        }

        if (state is AuditCreated) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Text('Audit successfully created'),
                  ],
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.all(12),
                duration: const Duration(seconds: 2),
              ),
            );
        }

        if (state is AuditUpdated) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Text('Audit successfully updated'),
                  ],
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.all(12),
                duration: const Duration(seconds: 2),
              ),
            );
        }

        // Update _lastAudits setiap kali dapat data baru
        if (state is AuditLoaded) {
          _lastAudits = state.audits;
          _isFirstLoad = false;
        }
      },
      builder: (context, state) {
        final isLoading = state is AuditLoading || state is AuditInitial;
        final audits = state is AuditLoaded ? state.audits : _lastAudits;

        // Hitung dari list yang sudah difilter, supaya sama dengan yang akan tampil.
        final cachedVisible = _applyFilter(
          _lastAudits,
          priorityOnly: isPriority,
        );

        // Skeleton hanya saat load pertama, atau saat refresh dan memang ada item
        // yang akan tampil. Kalau hasil akhirnya kosong, tetap tampilkan empty state.
        final showSkeleton =
            isLoading && (_isFirstLoad || cachedVisible.isNotEmpty);

        final skeletonCount = _isFirstLoad ? 3 : cachedVisible.length;
        final skeletonList = List.generate(
          skeletonCount,
          (_) => AuditEntity(
            id: '',
            scheduleId: '',
            title: 'Loading Audit Title Here',
            auditorName: 'Loading Auditor Name',
            isoTemplates: const ['ISO 9001:2015'],
            department: 'Department Name',
            date: DateTime.now(),
            description: '',
            isPriority: false,
            isFinished: false,
          ),
        );

        final displayList =
            showSkeleton
                ? skeletonList
                : _applyFilter(audits, priorityOnly: isPriority);

        Future<void> onRefresh() async {
          context.read<AuditBloc>().add(const LoadAudits());
          await context.read<AuditBloc>().stream.firstWhere(
            (s) => s is AuditLoaded || s is AuditError,
          );
        }

        // ✅ FIX: Hanya tampilkan "No Audit Data" kalau sudah selesai loading
        // dan benar-benar kosong
        if (!showSkeleton && displayList.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                Center(
                  child: Text(
                    'No Audit Data',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: onRefresh,
          child: Skeletonizer(
            // Skeletonizer hanya aktif saat first load
            enabled: showSkeleton,
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 100),
              itemCount: displayList.length,
              itemBuilder: (context, index) {
                final audit = displayList[index];
                return AuditCard(
                  audit: audit,

                  onEdit:
                      !_role.canCreateAudit
                          ? null
                          : () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => BlocProvider.value(
                                      value: context.read<AuditBloc>(),
                                      child: AuditFormPage(audit: audit),
                                    ),
                              ),
                            );
                          },

                  onChecklist:
                      audit.isFinished
                          ? null
                          // Auditee tidak mengerjakan checklist sama sekali;
                          // Auditor hanya untuk audit yang dia jadi PIC-nya.
                          : !_role.canRunChecklist ||
                              (_role == UserRole.auditorInternal &&
                                  audit.auditorName != _userName)
                          ? null
                          : () async {
                            await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => BlocProvider.value(
                                      value: context.read<AuditBloc>(),
                                      child: AuditChecklistPage(audit: audit),
                                    ),
                              ),
                            );
                          },

                  onDelete:
                      !_role.canCreateAudit
                          ? null
                          : () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder:
                                  (ctx) => AlertDialog(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    title: const Text('Delete Audit?'),
                                    content: Text(
                                      'Audit "${audit.title}" will be deleted permanently.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed:
                                            () => Navigator.pop(ctx, false),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.danger,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                        ),
                                        onPressed:
                                            () => Navigator.pop(ctx, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                            );
                            if (confirmed == true && context.mounted) {
                              context.read<AuditBloc>().add(
                                DeleteAuditEvent(audit: audit),
                              );
                            }
                          },
                );
              },
            ),
          ),
        );
      },
    );
  }
}