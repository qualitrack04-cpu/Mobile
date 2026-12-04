import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:core/app_colors.dart';

import '../../domain/entities/audit_entity.dart';
import '../../domain/entities/auditor_entity.dart';
import '../bloc/audit_bloc.dart';
import '../bloc/audit_event.dart';
import '../bloc/audit_state.dart';
import 'package:core/core.dart';
import 'package:core_services/core_services.dart';
import 'package:get_it/get_it.dart';

class AuditFormPage extends StatefulWidget {
  final AuditEntity? audit;

  const AuditFormPage({super.key, this.audit});

  @override
  State<AuditFormPage> createState() => _AuditFormPageState();
}

class _AuditFormPageState extends State<AuditFormPage> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _scrollController = ScrollController();
  final _formNotifier = ValueNotifier<int>(0);
  final _titleFocus = FocusNode();
  final _descriptionFocus = FocusNode();
  final _guard = FormGuard();
  late final GlobalKey _titleKey,
      _auditorKey,
      _isoKey,
      _deptKey,
      _dateKey,
      _descKey;
  List<AuditorEntity> _auditors = [];
  bool _isLoadingAuditors = true;

  List<String> _departments = [];

  List<String> _standards = [];
  List<ChecklistTemplateInfo> _templates = [];
  bool _isLoadingStandards = true;

  String? _selectedDepartment;
  DateTime? _selectedDate;
  bool _isPriority = false;
  String? _selectedIso;
  String? _selectedAuditorId;
  String? _selectedAuditorName;

  // ── Snapshot nilai awal saat mode edit ──────────────────────────────────
  String? _initialTitle;
  String? _initialDescription;
  String? _initialDepartment;
  DateTime? _initialDate;
  bool? _initialIsPriority;
  String? _initialIso;
  String? _initialAuditorId;
  // ─────────────────────────────────────────────────────────────────────────

  bool get _isEdit => widget.audit != null;

  String get _departmentValue => _selectedDepartment ?? '';
  // Apakah ada perubahan dari nilai awal (hanya relevan di mode edit)
  bool get _hasChanges {
    if (!_isEdit) return true; // mode create: selalu "ada perubahan"
    return _titleController.text.trim() != _initialTitle ||
        _descriptionController.text.trim() != _initialDescription ||
        _selectedDepartment != _initialDepartment ||
        _selectedDate != _initialDate ||
        _isPriority != _initialIsPriority ||
        _selectedIso != _initialIso ||
        _selectedAuditorId != _initialAuditorId;
  }

  bool get _isFormValid =>
      _titleController.text.trim().length >= 5 &&
      _descriptionController.text.trim().length >= 10 &&
      _selectedAuditorId != null &&
      _selectedDepartment != null &&
      _selectedDate != null &&
      _selectedIso != null;

  // Tombol aktif hanya jika form valid DAN (create || ada perubahan)
  bool get _canSubmit => _isFormValid && _hasChanges;

  @override
  void initState() {
    super.initState();

    _titleKey = _guard.register(
      isValid: () => _titleController.text.trim().length >= 5,
      focusNode: _titleFocus,
      message: 'Title is required (min. 5 characters).',
    );
    _auditorKey = _guard.register(
      isValid: () => _selectedAuditorId != null,
      message: 'Please choose an auditor.',
    );
    _isoKey = _guard.register(
      isValid: () => _selectedIso != null,
      message: 'Please select an ISO template.',
    );
    _deptKey = _guard.register(
      isValid: () => _selectedDepartment != null,
      message: 'Please select a department.',
    );
    _dateKey = _guard.register(
      isValid: () => _selectedDate != null,
      message: 'Please select an audit date.',
    );
    _descKey = _guard.register(
      isValid: () => _descriptionController.text.trim().length >= 10,
      focusNode: _descriptionFocus,
      message: 'Description is required (min. 10 characters).',
    );
    context.read<AuditBloc>().add(const LoadAuditors());

    if (_isEdit) {
      final audit = widget.audit!;

      _titleController.text = audit.title;
      _descriptionController.text = audit.description;
      _selectedAuditorName = audit.auditorName;
      _selectedAuditorId = audit.auditorId;
      _initialAuditorId = audit.auditorId;
      _selectedDepartment = audit.department.isEmpty ? null : audit.department;
      _selectedDate = audit.date;
      _isPriority = audit.isPriority;
      _selectedIso =
          audit.isoTemplates.isNotEmpty ? audit.isoTemplates.first : null;

      // Simpan snapshot awal
      _initialTitle = audit.title;
      _initialDescription = audit.description;
      _initialDepartment = _selectedDepartment;
      _initialDate = audit.date;
      _initialIsPriority = audit.isPriority;
      _initialIso = _selectedIso;
      // _initialAuditorId akan di-set setelah auditors selesai dimuat (di BlocListener)
    }

    // Trigger rebuild FAB setiap kali text field berubah
    _titleController.addListener(() => _formNotifier.value++);
    _descriptionController.addListener(() => _formNotifier.value++);
    _titleFocus.addListener(() => setState(() {}));
    _descriptionFocus.addListener(() => setState(() {}));
    _loadDepartments();
    _loadStandards();
    _loadTemplates();
  }

  Future<void> _loadStandards() async {
    setState(() => _isLoadingStandards = true);
    final list = await GetIt.I<DepartmentService>().getStandards(
      forceRefresh: true,
    );
    if (!mounted) return;
    setState(() {
      _standards = list; // persis daftar ISO aktif dari admin
      _isLoadingStandards = false;
    });
  }

  Future<void> _loadTemplates() async {
    final list = await GetIt.I<DepartmentService>().getChecklistTemplates(
      forceRefresh: true,
    );
    if (!mounted) return;
    setState(() => _templates = list);
  }

  /// Apakah ada template untuk pasangan ini. Null = tidak dibatasi.
  /// Kalau template gagal dimuat, tidak ada yang diblokir.
  bool _hasTemplate(String? iso, String? dept) {
    if (iso == null && dept == null) return true;
    if (_templates.isEmpty) return true;
    return _templates.any(
      (t) =>
          (iso == null || t.matchesStandard(iso)) &&
          (dept == null || t.matchesDepartment(dept)),
    );
  }

  List<String> get _visibleStandards {
    // Belum pilih department: tampilkan semua ISO aktif dari admin.
    final list =
        _selectedDepartment == null
            ? List<String>.from(_standards)
            : _standards
                .where((s) => _hasTemplate(s, _selectedDepartment))
                .toList();

    final current = _selectedIso;
    if (_isEdit &&
        current != null &&
        current == _initialIso &&
        !list.contains(current)) {
      list.insert(0, current);
    }
    return list;
  }

  List<String> get _visibleDepartments {
    // Belum pilih ISO: tampilkan semua department aktif dari admin.
    final list =
        _selectedIso == null
            ? List<String>.from(_departments)
            : _departments.where((d) => _hasTemplate(_selectedIso, d)).toList();

    final current = _selectedDepartment;
    if (_isEdit &&
        current != null &&
        current == _initialDepartment &&
        !list.contains(current)) {
      list.insert(0, current);
    }
    return list;
  }

  Future<void> _loadDepartments() async {
    final list = await GetIt.I<DepartmentService>().getActiveDepartments();
    if (!mounted) return;
    setState(() => _departments = list); // persis department aktif dari admin
  }

  void _resetIsoAndDepartment() {
    setState(() {
      _selectedIso = null;
      _selectedDepartment = null;
      _formNotifier.value++;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _scrollController.dispose();
    _formNotifier.dispose();
    _titleFocus.dispose();
    _descriptionFocus.dispose();
    _guard.dispose();
    super.dispose();
  }

  void _onSubmit() {
    if (!_canSubmit) return;

    final bloc = context.read<AuditBloc>();

    if (_isEdit) {
      bloc.add(
        UpdateAuditEvent(
          audit: widget.audit!,
          title: _titleController.text.trim(),
          auditorId: _selectedAuditorId!,
          auditorName: _selectedAuditorName ?? '',
          isoTemplates: [_selectedIso].whereType<String>().toList(),
          department: _departmentValue,
          date: _selectedDate!,
          description: _descriptionController.text.trim(),
          isPriority: _isPriority,
        ),
      );
    } else {
      bloc.add(
        CreateAuditEvent(
          title: _titleController.text.trim(),
          auditorId: _selectedAuditorId!,
          auditorName: _selectedAuditorName ?? '',
          isoTemplates: [_selectedIso].whereType<String>().toList(),
          department: _departmentValue,
          date: _selectedDate!,
          description: _descriptionController.text.trim(),
          isPriority: _isPriority,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    const double fabHeight = 58;
    const double fabBottomMargin = 16;
    const double extraPadding = 64;
    const double bottomPadding = fabHeight + fabBottomMargin + extraPadding;

    return BlocListener<AuditBloc, AuditState>(
      listener: (context, state) {
        if (state is AuditCreated) Navigator.pop(context);
        if (state is AuditUpdated) Navigator.pop(context);

        if (state is AuditorsLoaded) {
          setState(() {
            _isLoadingAuditors = false;
            _auditors = state.auditors;

            // Auditor lama yang sudah nonaktif tidak ada di daftar backend.
            // Kosongkan pilihan supaya user memilih ulang, bukan mengirim id basi.
            final activeIds =
                _auditors
                    .where((a) => a.role.startsWith('Auditor'))
                    .map((a) => a.id)
                    .toSet();
            if (_selectedAuditorId != null &&
                !activeIds.contains(_selectedAuditorId)) {
              _selectedAuditorId = null;
              _selectedAuditorName = null;
            }

            if (_isEdit && _selectedAuditorId == null) {
              final match =
                  _auditors
                      .where((a) => a.fullName == _selectedAuditorName)
                      .firstOrNull;
              if (match != null) {
                _selectedAuditorId = match.id;
                // Simpan juga ke snapshot awal supaya perbandingan akurat
                _initialAuditorId = match.id;
                _formNotifier.value++;
              }
            }
          });
        }

        if (state is AuditError) {
          setState(() => _isLoadingAuditors = false);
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
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          ),
          title: Text(
            _isEdit ? 'Edit Audit' : 'Create Audit',
            style: GoogleFonts.inter(
              fontSize: (screenWidth * 0.06).clamp(20.0, 24.0),
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: ListenableBuilder(
          listenable: Listenable.merge([
            _titleController,
            _descriptionController,
            _formNotifier,
          ]),
          builder: (context, _) {
            return BlocBuilder<AuditBloc, AuditState>(
              builder: (context, state) {
                final isLoading = state is AuditLoading;
                final canPress = _canSubmit && !isLoading;

                return Container(
                  margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.06),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      if (canPress)
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                    ],
                  ),
                  child: BlockedTapDetector(
                    blocked: !canPress && !isLoading,
                    onBlockedTap: _guard.validateAndFocus,
                    child: SizedBox(
                      width: double.infinity,
                      height: fabHeight,
                      child: ElevatedButton.icon(
                        onPressed: canPress ? _onSubmit : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          disabledBackgroundColor: AppColors.primaryMuted,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon:
                            isLoading
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                : const Icon(
                                  Icons.add_task_rounded,
                                  color: Colors.white,
                                ),
                        label: Text(
                          _isEdit ? 'Edit Plan' : 'Create Plan',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        body: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, bottomPadding),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _buildTextField(
                      label: 'TITLE',
                      controller: _titleController,
                      focusNode: _titleFocus,
                      hint: 'Input audit title',
                    ),
                    _buildAuditorDropdown(),
                    _buildIsoSection(),
                    _buildDepartmentDropdown(),
                    _buildDatePicker(),
                    _buildDescriptionField(),
                    _buildPrioritySwitch(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuditorDropdown() {
    return Container(
      key: _auditorKey,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AUDITOR NAME',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          if (_isLoadingAuditors)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text('Loading auditor list...'),
                ],
              ),
            )
          else if (_auditors.isEmpty)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryMuted.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.primaryLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Auditor list is not available',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.primaryLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() => _isLoadingAuditors = true);
                      context.read<AuditBloc>().add(const LoadAuditors());
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Reload',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value:
                    _auditors.any((a) => a.id == _selectedAuditorId)
                        ? _selectedAuditorId
                        : null,
                isExpanded: true,
                hint: Text(
                  'choose an auditor',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textDisabled,
                  ),
                ),
                items:
                    _auditors.where((a) => a.role.startsWith('Auditor')).map((
                      auditor,
                    ) {
                      return DropdownMenuItem<String>(
                        value: auditor.id,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              auditor.fullName,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              auditor.role == 'Auditor' ||
                                      auditor.role == 'AuditorInternal'
                                  ? 'Auditor Internal'
                                  : auditor.role,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                onChanged: (id) {
                  if (id == null) return;
                  final selected = _auditors.firstWhere((a) => a.id == id);
                  setState(() {
                    _selectedAuditorId = id;
                    _selectedAuditorName = selected.fullName;
                    _formNotifier.value++;
                  });
                },
              ),
            ),
          GuardedErrorText(
            guard: _guard,
            invalid: () => _selectedAuditorId == null,
            message: 'Please choose an auditor.',
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
  }) {
    const int minLength = 5;
    const int maxLength = 200;

    return Container(
      key: _titleKey,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            focusNode: focusNode,
            style: GoogleFonts.inter(fontSize: 12),
            textInputAction: TextInputAction.next,
            scrollPadding: const EdgeInsets.only(bottom: 120),
            maxLength: maxLength,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.inter(color: AppColors.textDisabled),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
          CharLimitHint(
            controller: controller,
            focusNode: focusNode,
            guard: _guard,
            minLength: minLength,
            maxLength: maxLength,
          ),
        ],
      ),
    );
  }

  Widget _buildIsoSection() {
    return Container(
      key: _isoKey,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ISO TEMPLATE',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  color: AppColors.textSecondary,
                ),
              ),
              if (_selectedIso != null || _selectedDepartment != null)
                InkWell(
                  onTap: _resetIsoAndDepartment,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      'Reset',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.action,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_isLoadingStandards)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text('Loading ISO list...'),
                ],
              ),
            )
          else if (_standards.isEmpty)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryMuted.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.primaryLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ISO list is not available',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.primaryLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _loadStandards,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Reload',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (_visibleStandards.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No ISO has a checklist for this department',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textDisabled,
                ),
              ),
            )
          else
            RadioGroup<String>(
              groupValue: _selectedIso,
              onChanged:
                  (value) => setState(() {
                    _selectedIso = value;
                    // Department yang tidak punya checklist untuk ISO ini dilepas.
                    if (_selectedDepartment != null &&
                        !_hasTemplate(value, _selectedDepartment)) {
                      _selectedDepartment = null;
                    }
                    _formNotifier.value++;
                  }),
              child: Column(
                children: [
                  for (final iso in _visibleStandards)
                    RadioListTile<String>(
                      value: iso, // nilai mentah, dikirim ke backend
                      title: Text(iso, style: GoogleFonts.inter(fontSize: 12)),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.primaryLight,
                    ),
                ],
              ),
            ),
          GuardedErrorText(
            guard: _guard,
            invalid: () => _selectedIso == null,
            message: 'Please select an ISO template.',
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentDropdown() {
    return Container(
      key: _deptKey,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DEPARTMENT',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AppColors.textSecondary,
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value:
                  _visibleDepartments.contains(_selectedDepartment)
                      ? _selectedDepartment
                      : null,
              isExpanded: true,
              hint: Text(
                _selectedIso != null && _visibleDepartments.isEmpty
                    ? 'No department has a checklist for this ISO'
                    : 'Select department',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  color: AppColors.textDisabled,
                ),
              ),
              items:
                  _visibleDepartments.map((raw) {
                    return DropdownMenuItem<String>(
                      value: raw,
                      child: Text(
                        DepartmentStyle.normalize(raw),
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
              onChanged:
                  (value) => setState(() {
                    _selectedDepartment = value;
                    // ISO yang tidak punya checklist di department ini dilepas.
                    if (_selectedIso != null &&
                        !_hasTemplate(_selectedIso, value)) {
                      _selectedIso = null;
                    }
                    _formNotifier.value++;
                  }),
            ),
          ),
          GuardedErrorText(
            guard: _guard,
            invalid: () => _selectedDepartment == null,
            message: 'Please select a department.',
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate =
        (_selectedDate != null && _selectedDate!.isBefore(today))
            ? _selectedDate!
            : today;

    return InkWell(
      key: _dateKey,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate ?? today,
          firstDate: firstDate,
          lastDate: DateTime(2030),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: AppColors.primaryLight,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          setState(() {
            _selectedDate = picked;
            _formNotifier.value++;
          });
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DATE',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _selectedDate == null
                          ? 'Select date'
                          : AppClock.formatDate(_selectedDate!, convert: false),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color:
                            _selectedDate == null
                                ? AppColors.textDisabled
                                : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  color: AppColors.primary,
                ),
              ],
            ),
            GuardedErrorText(
              guard: _guard,
              invalid: () => _selectedDate == null,
              message: 'Please select a date.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescriptionField() {
    const int minLength = 10;
    const int maxLength = 500;

    return Container(
      key: _descKey,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DESCRIPTION',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            focusNode: _descriptionFocus,
            maxLines: 2,
            maxLength: maxLength,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            style: GoogleFonts.inter(fontSize: 12),
            textInputAction: TextInputAction.done,
            scrollPadding: const EdgeInsets.only(bottom: 120),
            decoration: InputDecoration(
              hintText:
                  'Detail the non-conformance observed during the audit...',
              hintStyle: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textDisabled,
              ),
              border: InputBorder.none,
            ),
          ),
          CharLimitHint(
            controller: _descriptionController,
            focusNode: _descriptionFocus,
            guard: _guard,
            minLength: minLength,
            maxLength: maxLength,
          ),
        ],
      ),
    );
  }

  Widget _buildPrioritySwitch() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'PRIORITY',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AppColors.textSecondary,
            ),
          ),
          Switch(
            value: _isPriority,
            activeThumbColor: AppColors.primary,
            onChanged:
                (value) => setState(() {
                  _isPriority = value;
                  _formNotifier.value++; // trigger rebuild FAB
                }),
          ),
        ],
      ),
    );
  }
}
