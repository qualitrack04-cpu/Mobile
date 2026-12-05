import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finding/domain/entities/finding.dart';
import 'package:finding/domain/entities/finding_severity.dart';
import 'package:finding/domain/usecases/get_findings_page.dart';
import 'package:finding/presentation/bloc/finding_bloc.dart';
import 'package:finding/presentation/pages/finding_form_page.dart';
import 'package:finding/presentation/pages/finding_detail_page.dart';
import 'package:finding/presentation/pages/finding_edit_page.dart';
import 'package:get_it/get_it.dart';
import 'package:core/app_colors.dart';
import 'package:core_services/core_services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finding/presentation/widgets/finding_category_style.dart';
import 'package:finding/data/datasources/finding_remote_datasource.dart';

class FindingListPage extends StatelessWidget {
  const FindingListPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: GetIt.instance<FindingBloc>(),
      child: _FindingListView(isActive: isActive),
    );
  }
}

class _FindingListView extends StatefulWidget {
  const _FindingListView({required this.isActive});

  final bool isActive;

  @override
  State<_FindingListView> createState() => _FindingListViewState();
}

class _FindingListViewState extends State<_FindingListView> {
  late final PagedLoader<Finding> _loader;
  final _scrollController = ScrollController();

  UserRole _role = UserRole.unknown;
  String _userName = '';
  String _userId = '';

  // Filter kategori. null = All.
  List<FindingCategory> _categories = [];
  FindingCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _loader = PagedLoader<Finding>(
      idOf: (f) => f.id,
      // Dibaca saat dipanggil, jadi selalu memakai kategori terpilih.
      fetch: (page, size) => GetIt.instance<GetFindingsPage>()(
        categoryName: _selectedCategory?.name,
        page: page,
        size: size,
      ),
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

  /// Tab Finding dibuka lagi dari tab lain: muat ulang dari halaman 1.
  @override
  void didUpdateWidget(covariant _FindingListView oldWidget) {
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

  /// Memuat kategori (sekaligus mendaftarkan warnanya ke
  /// [FindingCategoryStyle]) lalu menyimpannya untuk chip filter.
  Future<void> _syncColors() async {
    try {
      final list =
          await GetIt.instance<FindingRemoteDatasource>().getCategories();
      if (!mounted) return;
      setState(() {
        // Urutan mengikuti System Configuration (admin), tanpa sort lokal.
        _categories = [...list];
        // Kategori terpilih bisa saja sudah dinonaktifkan admin.
        if (_selectedCategory != null &&
            !_categories.contains(_selectedCategory)) {
          _selectedCategory = null;
          _loader.reload(clear: true);
        }
      });
    } catch (_) {
      // Gagal diam-diam: chip lama dan warna lama tetap dipakai.
    }
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _role = UserRole.fromApi(prefs.getString('user_role'));
        _userName = prefs.getString('user_name') ?? '';
        _userId = prefs.getString('user_id') ?? '';
      });
    }
  }

  void _selectCategory(FindingCategory? category) {
    if (_selectedCategory == category) return;
    setState(() => _selectedCategory = category);
    _loader.reload(clear: true);
  }

  List<Finding> _skeletonList() => List.generate(
    3,
    (_) => Finding(
      id: '',
      title: 'Loading Title',
      category: const FindingCategory(id: '', name: 'OFI'),
      description: 'Loading Description Here',
      clauseRef: '-',
      foundAt: DateTime.now(),
      status: FindingStatus.open,
      department: 'Department Name',
      reporter: '',
      reporterId: '',
    ),
  );

  // ------------------------------------------------------------ filter chip

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 2),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _categories.length + 1,
          separatorBuilder: (context, index) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final category = index == 0 ? null : _categories[index - 1];
            final selected = _selectedCategory == category;
            final color = category == null
                ? AppColors.action
                : FindingCategoryStyle.color(category.name);

            return GestureDetector(
              onTap: () => _selectCategory(category),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? Color.alphaBlend(
                          color.withValues(alpha: 0.08),
                          Colors.white,
                        )
                      : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected ? color : AppColors.border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (category != null) ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      category?.label ?? 'All',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? color : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          'Findings',
          style: GoogleFonts.inter(
            fontSize: (screenWidth * 0.06).clamp(20.0, 24.0),
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          Expanded(
            child: ListenableBuilder(
              listenable: _loader,
              builder: (context, _) => _buildList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_loader.status == LoadStatus.failure && _loader.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loader.reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
            Icon(
              Icons.cloud_off_outlined,
              size: 40,
              color: AppColors.textDisabled,
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                _loader.error ?? 'Failed to load findings.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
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
    final findings = isLoading ? _skeletonList() : _loader.items;
    final selected = _selectedCategory;

    // Kalau halaman pertama belum memenuhi layar, tidak ada scroll yang
    // memicu load-more, jadi dicek setelah frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeLoadMore();
    });

    return Stack(
      children: [
        if (!isLoading && findings.isEmpty)
          Center(
            child: Text(
              selected == null
                  ? 'No Finding is available'
                  : 'No ${selected.label} finding',
              style: const TextStyle(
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
                for (var i = 0; i < findings.length; i++)
                  _FindingCard(
                    key: findings[i].id.isEmpty
                        ? ValueKey('skeleton_$i')
                        : ValueKey(findings[i].id),
                    finding: findings[i],
                    role: _role,
                    userName: _userName,
                    userId: _userId,
                    onChanged: _loader.reload,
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

        // FAB tambah finding baru
        if (_role.canCreateFinding)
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
                      final bloc = context.read<FindingBloc>();

                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BlocProvider.value(
                            value: bloc,
                            child: const FindingFormPage(),
                          ),
                        ),
                      );

                      // FindingFormPage mengembalikan Finding saat berhasil
                      if (result != null && mounted) _loader.reload();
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

class _FindingCard extends StatelessWidget {
  final Finding finding;
  final UserRole role;
  final String userName;
  final String userId;

  /// Dipanggil setelah finding berhasil diubah, untuk memuat ulang daftar.
  final VoidCallback onChanged;

  const _FindingCard({
    super.key,
    required this.finding,
    required this.role,
    required this.userName,
    required this.userId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FindingDetailPage(findingId: finding.id),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _getCardBackgroundColor(),
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: _getBorderColor(), width: 4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris atas: title + badge category
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      finding.title.isNotEmpty
                          ? finding.title
                          : finding.description, // fallback data lama
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0D2B55),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCategoryBadge(),
                ],
              ),
              const SizedBox(height: 8),

              Text(
                finding.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 12),

              // Baris bawah: tombol Edit (kiri) + Details (kanan)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Quality Manager boleh mengubah finding siapa pun;
                  // role lain hanya finding yang dia laporkan sendiri.
                  if (role.canEditOthersFinding || finding.reporter == userName)
                    GestureDetector(
                      onTap: () async {
                        final bloc = context.read<FindingBloc>();
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BlocProvider.value(
                              value: bloc,
                              child: FindingEditPage(finding: finding),
                            ),
                          ),
                        );
                        // FindingEditPage mengembalikan Finding saat berhasil
                        if (result != null) onChanged();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9EEF3),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFCDD5DE),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Edit',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              FindingDetailPage(findingId: finding.id),
                        ),
                      );
                    },
                    child: const Row(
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
      ),
    );
  }

  Color _getCardBackgroundColor() =>
      finding.id.isEmpty
          ? Colors.grey.shade100
          : FindingCategoryStyle.cardBackground(finding.category.name);

  Color _getBorderColor() =>
      finding.id.isEmpty
          ? Colors.grey.shade300
          : FindingCategoryStyle.color(finding.category.name);

  String _getBadgeLabel() => finding.category.label;

  Color _getBadgeColor() =>
      FindingCategoryStyle.badgeBackground(finding.category.name);

  Color _getBadgeTextColor() =>
      FindingCategoryStyle.color(finding.category.name);

  Widget _buildCategoryBadge() {
    if (finding.id.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _getBadgeColor(),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _getBadgeLabel(),
        style: TextStyle(
          color: _getBadgeTextColor(),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}