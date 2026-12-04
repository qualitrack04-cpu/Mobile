import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:core_services/services/api_service.dart';
import 'package:capa/presentation/bloc/capa_bloc.dart';
import 'package:capa/presentation/bloc/capa_event.dart';
import 'package:capa/presentation/bloc/capa_state.dart';
import 'package:core/core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:core_services/services/paged_result.dart';

class CapaFormPage extends StatefulWidget {
  final String? findingId;

  const CapaFormPage({super.key, this.findingId});

  @override
  State<CapaFormPage> createState() => _CapaFormPageState();
}

class _CapaFormPageState extends State<CapaFormPage> {
  final _guard = FormGuard();
  late final GlobalKey _titleKey, _findingKey, _descKey, _actionKey, _picKey;

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _actionController = TextEditingController();
  final _titleFocus = FocusNode();
  final _descriptionFocus = FocusNode();
  final _actionFocus = FocusNode();
  DateTime? _selectedDeadline = DateTime.now();
  String? _selectedFindingId;
  String? _selectedPicId;

  // Data dari backend
  List<Map<String, String>> _findings = [];
  List<Map<String, String>> _users = [];
  bool _isLoadingData = true;
  String? _loadError;

  bool get _isFormValid =>
      _titleController.text.trim().length >= 5 &&
      _selectedFindingId != null &&
      _descriptionController.text.trim().length >= 10 &&
      _actionController.text.trim().length >= 10 &&
      _selectedPicId != null &&
      _selectedDeadline != null;

  @override
  void initState() {
    super.initState();

    // Urutan register harus sama dengan urutan tampil di layar.
    _titleKey = _guard.register(
      isValid: () => _titleController.text.trim().length >= 5,
      focusNode: _titleFocus,
      message: 'Title is required (min. 5 characters).',
    );
    _findingKey = _guard.register(
      isValid: () => _selectedFindingId != null,
      message: 'Please select a finding.',
    );
    _descKey = _guard.register(
      isValid: () => _descriptionController.text.trim().length >= 10,
      focusNode: _descriptionFocus,
      message: 'Description is required (min. 10 characters).',
    );
    _actionKey = _guard.register(
      isValid: () => _actionController.text.trim().length >= 10,
      focusNode: _actionFocus,
      message: 'Action is required (min. 10 characters).',
    );
    _picKey = _guard.register(
      isValid: () => _selectedPicId != null,
      message: 'Please select a person in charge.',
    );

    if (widget.findingId != null) {
      _selectedFindingId = widget.findingId;
    }
    _titleController.addListener(() => setState(() {}));
    _descriptionController.addListener(() => setState(() {}));
    _actionController.addListener(() => setState(() {}));
    _titleFocus.addListener(() => setState(() {}));
    _descriptionFocus.addListener(() => setState(() {}));
    _actionFocus.addListener(() => setState(() {}));
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoadingData = true;
      _loadError = null;
    });

    final api = GetIt.instance<ApiService>();
    List<Map<String, String>> fetchedFindings = [];
    List<Map<String, String>> fetchedUsers = [];
    List<String> errors = [];

    // Load findings
    try {
      final findingsRaw = await api.getAllPages('/api/findings/without-capa');
      fetchedFindings =
          findingsRaw.map((f) {
            final title = f['title'] as String? ?? '';
            final desc = f['description'] as String? ?? '';
            final label = title.isNotEmpty ? title : desc;
            return {'id': f['id'] as String, 'title': label};
          }).toList();
    } catch (e) {
      errors.add('Failed to load findings.');
    }

    try {
      final usersRaw = await api.getAllPages('/api/users/pic-candidates');
      fetchedUsers =
          usersRaw
              .map(
                (u) => {
                  'id': u['id'] as String,
                  'name': u['fullName'] as String,
                },
              )
              .toList();
    } catch (e) {
      errors.add('Failed to load users and assignees.');
    }

    if (mounted) {
      setState(() {
        _findings = fetchedFindings;
        _users = fetchedUsers;
        _isLoadingData = false;
        if (errors.isNotEmpty) {
          _loadError = errors.join(' | ');
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _actionController.dispose();
    _titleFocus.dispose();
    _descriptionFocus.dispose();
    _actionFocus.dispose();
    _guard.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF2F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Create CAPA',
          style: GoogleFonts.inter(
            fontSize: (screenWidth * 0.06).clamp(20.0, 24.0),
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
      body: BlocConsumer<CapaBloc, CapaState>(
        listener: (context, state) {
          if (state is CapaCreated) {
            ScaffoldMessenger.of(context).clearSnackBars();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('CAPA successfully created!'),
                backgroundColor: Colors.green,
              ),
            );
            Navigator.pop(context, true);
          }
          if (state is CapaError) {
            ScaffoldMessenger.of(context).clearSnackBars();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          // Tampilkan error banner jika gagal load data
          return Column(
            children: [
              if (_loadError != null)
                Container(
                  width: double.infinity,
                  color: Colors.red.shade50,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _loadError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _loadData,
                        child: const Text(
                          'Try again',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            _buildTextField(
                              fieldKey: _titleKey,
                              label: 'TITLE',
                              controller: _titleController,
                              focusNode: _titleFocus,
                              hint: 'Enter the capa title...',
                              minLength: 5,
                              maxLength: 200,
                            ),
                            _buildDivider(),
                            _buildFindingDropdown(),
                            _buildDivider(),
                            _buildTextField(
                              fieldKey: _descKey,
                              label: 'DESCRIPTION',
                              controller: _descriptionController,
                              focusNode: _descriptionFocus,
                              hint:
                                  'Detail the non-conformance observed during the audit...',
                              maxLines: 4,
                              minLength: 10,
                              maxLength: 1000,
                            ),
                            _buildDivider(),
                            _buildTextField(
                              fieldKey: _actionKey,
                              label: 'ACTION',
                              controller: _actionController,
                              focusNode: _actionFocus,
                              hint:
                                  'Detail the corrective action to be taken...',
                              maxLines: 4,
                              minLength: 10,
                              maxLength: 1000,
                            ),
                            _buildDivider(),
                            _buildPicDropdown(),
                            _buildDivider(),
                            _buildDateField(context),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      _buildSubmitButton(context, state),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE));
  }

  Widget _buildTextField({
    required GlobalKey fieldKey,
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    int maxLines = 1,
    int? minLength,
    int? maxLength,
  }) {
    return Padding(
      key: fieldKey,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            focusNode: focusNode,
            maxLines: maxLines,
            maxLength: maxLength,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            style: const TextStyle(fontSize: 15),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.black26, fontSize: 14),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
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

  Widget _buildFindingDropdown() {
    return Padding(
      key: _findingKey,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FINDINGS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
              letterSpacing: 0.5,
            ),
          ),
          _isLoadingData
              ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black38,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Loading...',
                      style: TextStyle(color: Colors.black38, fontSize: 14),
                    ),
                  ],
                ),
              )
              : _findings.isEmpty
              ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'No findings available.',
                      style: TextStyle(color: Colors.black45, fontSize: 14),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _loadData,
                      child: const Text(
                        'Refresh',
                        style: TextStyle(color: Colors.blue, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )
              : DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedFindingId,
                  isExpanded: true,
                  hint: const Text(
                    'Select Finding',
                    style: TextStyle(color: Colors.black26, fontSize: 14),
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.black54,
                  ),
                  items:
                      _findings.map((finding) {
                        return DropdownMenuItem(
                          value: finding['id'],
                          child: Text(
                            finding['title']!,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedFindingId = value);
                  },
                ),
              ),
          GuardedErrorText(
            guard: _guard,
            invalid: () => _selectedFindingId == null,
            message: 'Please select a finding.',
          ),
        ],
      ),
    );
  }

  Widget _buildPicDropdown() {
    return Padding(
      key: _picKey,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PERSON IN CHARGE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
              letterSpacing: 0.5,
            ),
          ),
          _isLoadingData
              ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black38,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Loading...',
                      style: TextStyle(color: Colors.black38, fontSize: 14),
                    ),
                  ],
                ),
              )
              : _users.isEmpty
              ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'No users available.',
                      style: TextStyle(color: Colors.black45, fontSize: 14),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _loadData,
                      child: const Text(
                        'Refresh',
                        style: TextStyle(color: Colors.blue, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )
              : DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedPicId,
                  isExpanded: true,
                  hint: const Text(
                    'Select Person In Charge',
                    style: TextStyle(color: Colors.black26, fontSize: 14),
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.black54,
                  ),
                  items:
                      _users.map((user) {
                        return DropdownMenuItem(
                          value: user['id'],
                          child: Text(
                            user['name']!,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedPicId = value);
                  },
                ),
              ),
          GuardedErrorText(
            guard: _guard,
            invalid: () => _selectedPicId == null,
            message: 'Please select a person in charge.',
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DATE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDeadline ?? today,
                firstDate: today,
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                setState(() => _selectedDeadline = picked);
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedDeadline != null
                      ? AppClock.formatDate(_selectedDeadline!, convert: false)
                      : 'Select a deadline date...',
                  style: TextStyle(
                    fontSize: 15,
                    color:
                        _selectedDeadline != null
                            ? Colors.black87
                            : Colors.black26,
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  color: Colors.black54,
                  size: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(BuildContext context, CapaState state) {
    return BlockedTapDetector(
      blocked: state is! CapaLoading && !_isFormValid,
      onBlockedTap: _guard.validateAndFocus,
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed:
              (state is CapaLoading || !_isFormValid)
                  ? null
                  : () => _onSubmit(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0D2B55),
            disabledBackgroundColor: const Color(
              0xFF0D2B55,
            ).withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child:
              state is CapaLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                  : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Submit CAPA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.send, color: Colors.white),
                    ],
                  ),
        ),
      ),
    );
  }

  void _onSubmit(BuildContext context) {
    ScaffoldMessenger.of(context).clearSnackBars();

    context.read<CapaBloc>().add(
      CreateCapaEvent(
        findingId: _selectedFindingId!,
        rootCause: _titleController.text.trim(),
        correctiveAction: _actionController.text.trim(),
        preventiveAction: _descriptionController.text.trim(),
        picId: _selectedPicId!,
        deadline: _selectedDeadline!,
      ),
    );
  }
}
