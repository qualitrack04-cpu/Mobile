import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:core/app_colors.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:core_services/core_services.dart';

import '../../domain/entities/audit_entity.dart';
import '../../domain/usecases/get_audits_page.dart';
import '../bloc/audit_bloc.dart';
import '../bloc/audit_event.dart';
import '../bloc/audit_state.dart';
import '../widgets/audit_card.dart';
import '../widgets/audit_filter.dart';
import 'audit_form_page.dart';
import 'audit_checklist_page.dart';

class AuditListPage extends StatelessWidget {
  const AuditListPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: GetIt.instance<AuditBloc>(),
      child: _AuditListView(isActive: isActive),
    );
  }
}

class _AuditListView extends StatefulWidget {
  const _AuditListView({required this.isActive});

  final bool isActive;

  @override
  State<_AuditListView> createState() => _AuditListViewState();
}

class _AuditListViewState extends State<_AuditListView> {
  late final PageController _pageController;
  late final PagedLoader<AuditEntity> _allLoader;
  late final PagedLoader<AuditEntity> _priorityLoader;
  final _allScroll = ScrollController();
  final _priorityScroll = ScrollController();

  UserRole _role = UserRole.unknown;
  String _userName = '';

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);

    _allLoader = _newLoader('all');
    _priorityLoader = _newLoader('priority');
    _allLoader.reload();
    _priorityLoader.reload();

    _allScroll.addListener(() => _maybeLoadMore(_allLoader, _allScroll));
    _priorityScroll.addListener(
      () => _maybeLoadMore(_priorityLoader, _priorityScroll),
    );
    _loadUserRole();
  }

  PagedLoader<AuditEntity> _newLoader(String filter) {
    return PagedLoader<AuditEntity>(
      idOf: (a) => a.id,
      fetch:
          (page, size) => GetIt.instance<GetAuditsPage>()(
            filter: filter,
            page: page,
            size: size,
          ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _allScroll.dispose();
    _priorityScroll.dispose();
    _allLoader.dispose();
    _priorityLoader.dispose();
    super.dispose();
  }

  /// Tab Audit dibuka lagi dari tab lain: muat ulang kedua daftar.
  @override
  void didUpdateWidget(covariant _AuditListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _reloadAll();
  }

  void _reloadAll() {
    _allLoader.reload();
    _priorityLoader.reload();
  }

  void _maybeLoadMore(
    PagedLoader<AuditEntity> loader,
    ScrollController controller,
  ) {
    if (controller.hasClients && controller.position.extentAfter < 400) {
      loader.loadMore();
    }
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _role = UserRole.fromApi(prefs.getString('user_role'));
        _userName = prefs.getString('user_name') ?? '';
      });
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars() // sebelumnya: hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: isError ? AppColors.danger : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(12),
          duration: Duration(seconds: isError ? 4 : 2),
        ),
      );
  }

  List<AuditEntity> _skeletonList() => List.generate(
    3,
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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final fabSize = (screenWidth * 0.18).clamp(64.0, 88.0);

    return BlocListener<AuditBloc, AuditState>(
      listener: (context, state) {
        if (state is AuditError) {
          _showSnack(state.message, isError: true);
        } else if (state is AuditCreated) {
          _showSnack('Audit successfully created');
          _reloadAll();
        } else if (state is AuditUpdated) {
          _showSnack('Audit successfully updated');
          _reloadAll();
        } else if (state is AuditDeleted) {
          _showSnack('Audit successfully deleted');
          _reloadAll();
        } else if (state is AuditMarkedFinished) {
          _reloadAll();
        }
      },
      child: Scaffold(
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
              onChanged: (isPriority) {
                _pageController.animateToPage(
                  isPriority ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                children: [
                  _buildTab(_allLoader, _allScroll),
                  _buildTab(_priorityLoader, _priorityScroll),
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
      ),
    );
  }

  Widget _buildTab(
    PagedLoader<AuditEntity> loader,
    ScrollController controller,
  ) {
    return ListenableBuilder(
      listenable: loader,
      builder: (context, _) {
        // Gagal pada pemuatan pertama.
        if (loader.status == LoadStatus.failure && loader.items.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: loader.reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 40,
                  color: AppColors.textDisabled,
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    loader.error ?? 'Failed to load audits.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                TextButton(
                  onPressed: loader.reload,
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }

        final isLoading = loader.isFirstLoading;

        // Kosong setelah selesai memuat.
        if (!isLoading && loader.items.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: loader.reload,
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

        final audits = isLoading ? _skeletonList() : loader.items;

        // Kalau halaman pertama belum memenuhi layar, tidak ada scroll yang
        // memicu load-more, jadi dicek setelah frame.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _maybeLoadMore(loader, controller);
        });

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: loader.reload,
          child: Skeletonizer(
            enabled: isLoading,
            child: ListView.builder(
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 100),
              itemCount: audits.length + 1, // +1 untuk footer
              itemBuilder: (context, index) {
                if (index == audits.length) return _buildFooter(loader);
                return _buildCard(audits[index]);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter(PagedLoader<AuditEntity> loader) {
    if (loader.isLoadingMore) {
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
    if (loader.loadMoreError != null) {
      return TextButton(
        onPressed: () => loader.loadMore(retry: true),
        child: Text(loader.loadMoreError!),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildCard(AuditEntity audit) {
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

      onChecklistBlocked:
          audit.isFinished
              ? null
              : () => _showSnack(
                'You cannot open this checklist because it is not your assigned task.',
                isError: true,
              ),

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
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.danger,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                );
                if (confirmed == true && mounted) {
                  context.read<AuditBloc>().add(DeleteAuditEvent(audit: audit));
                }
              },
    );
  }
}
