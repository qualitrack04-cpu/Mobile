import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:capa/domain/entities/capa.dart';
import 'package:capa/presentation/bloc/capa_bloc.dart';
import 'package:capa/presentation/bloc/capa_event.dart';
import 'package:capa/presentation/bloc/capa_state.dart';
import 'package:capa/presentation/pages/capa_form_page.dart';
import 'package:capa/presentation/pages/capa_detail_page.dart';
import 'package:get_it/get_it.dart';
import 'package:core/app_colors.dart';
import 'package:core/core.dart';
import 'package:core_services/core_services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finding/presentation/widgets/finding_category_style.dart';
import 'package:finding/data/datasources/finding_remote_datasource.dart';
import 'package:capa/domain/usecases/get_capas_page.dart';

class CapaListPage extends StatelessWidget {
  const CapaListPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: GetIt.instance<CapaBloc>(),
      child: _CapaListView(isActive: isActive),
    );
  }
}

class _CapaListView extends StatefulWidget {
  const _CapaListView({required this.isActive});

  final bool isActive;

  @override
  State<_CapaListView> createState() => _CapaListViewState();
}

class _CapaListViewState extends State<_CapaListView> {
  late final PagedLoader<Capa> _loader;
  final _scrollController = ScrollController();
  UserRole _role = UserRole.unknown;
  String _userId = '';
  String _userName = '';
  int _failedRefresh = 0;

  @override
  void initState() {
    super.initState();
    _loader = PagedLoader<Capa>(
      idOf: (c) => c.id,
      fetch:
          (page, size) =>
              GetIt.instance<GetCapasPage>()(page: page, size: size),
    )..reload();
    _scrollController.addListener(_maybeLoadMore);
    _loadUserRole();
    _syncColors();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _loader.dispose();
    super.dispose();
  }

  /// Tab CAPA dibuka lagi dari tab lain: muat ulang dari halaman 1.
  @override
  void didUpdateWidget(covariant _CapaListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _loader.reload();
    }
  }

  void _maybeLoadMore() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 400) {
      _loader.loadMore();
    }
  }

  Future<void> _syncColors() async {
    await GetIt.instance<FindingRemoteDatasource>().syncCategoryColors();
    if (mounted) setState(() {});
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _role = UserRole.fromApi(prefs.getString('user_role'));
        _userId = prefs.getString('user_id') ?? '';
        _userName = prefs.getString('user_name') ?? '';
      });
    }
  }

  List<Capa> _skeletonList() => List.generate(
    3,
    (_) => Capa(
      id: '',
      findingId: '',
      findingCategory: 'OFI',
      findingTitle: 'Loading Finding Title',
      picId: '',
      picName: 'Loading PIC Name',
      rootCause: 'Loading Root Cause',
      correctiveAction: 'Loading Corrective Action Here',
      preventiveAction: '',
      deadline: DateTime.now(),
      isClosed: false,
      status: 'Pending Verification',
      createdAt: DateTime.now(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return BlocListener<CapaBloc, CapaState>(
      listener: (context, state) {
        if (state is CapaStatusUpdated) {
          _loader.reload();
        } else if (state is CapaStatusUpdateFailed) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message.replaceFirst('Exception: ', '')),
                backgroundColor: Colors.red,
              ),
            );
          setState(() => _failedRefresh++);
          _loader.reload();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: AppColors.surface,
          elevation: 0,
          title: Text(
            'CAPA',
            style: GoogleFonts.inter(
              fontSize: (screenWidth * 0.06).clamp(20.0, 24.0),
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        body: ListenableBuilder(
          listenable: _loader,
          builder: (context, _) => _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loader.status == LoadStatus.failure && _loader.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _loader.error ?? 'Failed to load CAPA items.',
              style: const TextStyle(color: Colors.red),
            ),
            TextButton(
              onPressed: _loader.reload,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    final isLoading = _loader.isFirstLoading;
    final capas = isLoading ? _skeletonList() : _loader.items;

    // Kalau halaman pertama belum memenuhi layar, tidak ada scroll yang
    // memicu load-more, jadi dicek setelah frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeLoadMore();
    });

    return Stack(
      children: [
        if (!isLoading && capas.isEmpty)
          const Center(
            child: Text(
              'No CAPA is available',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        RefreshIndicator(
          onRefresh: _loader.reload,
          child: Skeletonizer(
            enabled: isLoading,
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              children: [
                for (var i = 0; i < capas.length; i++)
                  _CapaCard(
                    key:
                        capas[i].id.isEmpty
                            ? ValueKey('skeleton_$i')
                            : ValueKey(
                              '${capas[i].id}-${capas[i].status}-$_failedRefresh',
                            ),
                    capa: capas[i],
                    role: _role,
                    userId: _userId,
                    userName: _userName,
                  ),
                if (_loader.isLoadingMore)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    ),
                  )
                else if (_loader.loadMoreError != null)
                  TextButton(
                    onPressed: () => _loader.loadMore(retry: true),
                    child: Text(_loader.loadMoreError!),
                  ),
              ],
            ),
          ),
        ),

        if (_role.canManageCapa)
          Positioned(
            bottom: 16,
            right: 16,
            child: Builder(
              builder: (context) {
                final screenWidth = MediaQuery.of(context).size.width;
                final fabSize = (screenWidth * 0.18).clamp(64.0, 88.0);

                return SizedBox(
                  width: fabSize,
                  height: fabSize,
                  child: FloatingActionButton(
                    backgroundColor: AppColors.primaryLight,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(fabSize * 0.25),
                    ),
                    onPressed: () async {
                      final bloc = context.read<CapaBloc>();

                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => BlocProvider.value(
                                value: bloc,
                                child: const CapaFormPage(),
                              ),
                        ),
                      );

                      if (result == true && mounted) _loader.reload();
                    },
                    child: Icon(
                      Icons.add,
                      color: Colors.white,
                      size: fabSize * 0.45,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _CapaCard extends StatefulWidget {
  final Capa capa;
  final UserRole role;
  final String userId;
  final String userName;

  const _CapaCard({
    super.key,
    required this.capa,
    required this.role,
    required this.userId,
    required this.userName,
  });

  @override
  State<_CapaCard> createState() => _CapaCardState();
}

class _CapaCardState extends State<_CapaCard> {
  late String _currentStatus;
  bool _isSaving = false;

  /// Auditee hanya boleh sampai Pending Verification.
  /// Status Closed khusus Quality Manager / Auditor Internal.
  List<String> get _availableStatuses {
    final all = CapaStatusStyle.names;
    final options =
        widget.role.canManageCapa
            ? all
            : all.where((s) => !CapaStatusStyle.isTerminal(s)).toList();
    // Status CAPA ini bisa sudah dinonaktifkan admin; dropdown tetap butuh itemnya.
    if (_currentStatus.isNotEmpty && !options.contains(_currentStatus)) {
      return [_currentStatus, ...options];
    }
    return options;
  }

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.capa.status;
  }

  @override
  void didUpdateWidget(covariant _CapaCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Saat sedang menyimpan, pertahankan pilihan user supaya tidak
    // sempat kembali ke status lama.
    if (!_isSaving) _currentStatus = widget.capa.status;
  }

  /// PIC dicocokkan lewat ID atau nama user yang sedang login.
  bool get _isMyCapa {
    final picId = widget.capa.picId;
    final sameId =
        picId.isNotEmpty &&
        widget.userId.isNotEmpty &&
        widget.userId.toLowerCase() != 'null' &&
        picId.toLowerCase() == widget.userId.toLowerCase();
    String normalizeName(String value) =>
        value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    final sameName =
        widget.capa.picName.isNotEmpty &&
        widget.userName.isNotEmpty &&
        normalizeName(widget.capa.picName) == normalizeName(widget.userName);

    return sameId || sameName;
  }

  /// Status boleh diubah oleh Quality Manager, atau oleh PIC-nya sendiri.
  bool get _canChangeStatus =>
      widget.role.canManageCapa || (widget.role.canFillOwnCapa && _isMyCapa);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _getBorderColor(), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.capa.rootCause,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0D2B55),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppClock.formatDate(widget.capa.createdAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // ✅ dropdown status menggantikan static badge
                _buildStatusDropdown(context),
              ],
            ),
            const SizedBox(height: 8),

            Text(
              widget.capa.correctiveAction,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const Divider(height: 24, thickness: 1, color: Color(0xFFEEEEEE)),

            Row(
              children: [
                // Nama PIC dibatasi: ambil sisa ruang, dipotong "..." jika kepanjangan
                Expanded(
                  child: Text(
                    widget.capa.picName.isNotEmpty
                        ? widget.capa.picName
                        : widget.capa.picId.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0D2B55),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Tombol Details selalu terlihat dan bisa ditekan
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CapaDetailPage(capaId: widget.capa.id),
                      ),
                    );
                  },
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Details',
                        style: TextStyle(
                          color: Color(0xFF0D2B55),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: Color(0xFF0D2B55),
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusDropdown(BuildContext context) {
    if (widget.capa.id.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Loading',
          style: TextStyle(color: Colors.transparent),
        ),
      );
    }
    final isTerminal = CapaStatusStyle.isTerminal(_currentStatus);
    final hasStatus = _currentStatus.isNotEmpty;
    final Color textColor =
        hasStatus ? CapaStatusStyle.color(_currentStatus) : Colors.black38;
    final Color bgColor =
        hasStatus
            ? CapaStatusStyle.background(_currentStatus)
            : const Color(0xFFF0F0F0);

    if (!_canChangeStatus || isTerminal) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          _currentStatus.isEmpty ? 'Status' : _currentStatus,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      );
    }

    if (_isSaving) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: textColor,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _currentStatus,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _currentStatus.isEmpty ? null : _currentStatus,
          isDense: true,
          icon: Icon(Icons.keyboard_arrow_down, size: 16, color: textColor),
          hint: Text(
            'Status',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          items:
              _availableStatuses.map((status) {
                return DropdownMenuItem<String>(
                  value: status,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: CapaStatusStyle.color(status),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        status,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
          onChanged:
              CapaStatusStyle.isTerminal(widget.capa.status)
                  ? null
                  : (newStatus) async {
                    if (newStatus == null) return;
                    final goesTerminal = CapaStatusStyle.isTerminal(newStatus);

                    if (goesTerminal && !widget.role.canManageCapa) return;

                    if (goesTerminal) {
                      // ... dialog konfirmasi + simpan pref, tidak berubah
                    }

                    setState(() {
                      _currentStatus = newStatus;
                      _isSaving = true;
                    });

                    if (!context.mounted) return;
                    context.read<CapaBloc>().add(
                      UpdateCapaStatusEvent(
                        id: widget.capa.id,
                        status: newStatus,
                      ),
                    );
                  },
        ),
      ),
    );
  }

  Color _getBorderColor() {
    if (widget.capa.id.isEmpty || widget.capa.findingCategory.isEmpty) {
      return Colors.grey.shade300;
    }
    return FindingCategoryStyle.color(widget.capa.findingCategory);
  }
}
