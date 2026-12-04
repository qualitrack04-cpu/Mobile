import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'spc_card.dart';

class SpcParameterForm extends StatelessWidget {
  const SpcParameterForm({
    super.key,
    required this.guard,
    required this.nameKey,
    required this.targetKey,
    required this.unitKey,
    required this.parameterNameController,
    required this.targetController,
    required this.lslController,
    required this.uslController,
    required this.parameterNameFocus,
    required this.targetFocus,
    required this.selectedUnit,
    required this.onUnitChanged,
    this.units = const [],
    this.isLoadingUnits = false,
    this.enabled = true,
  });

  final FormGuard guard;
  final GlobalKey nameKey;
  final GlobalKey targetKey;
  final GlobalKey unitKey;

  final TextEditingController parameterNameController;
  final TextEditingController targetController;
  final TextEditingController lslController;
  final TextEditingController uslController;
  final FocusNode parameterNameFocus;
  final FocusNode targetFocus;
  final String? selectedUnit;
  final ValueChanged<String?> onUnitChanged;

  /// Pilihan unit. Default ke [kSpcUnits] bila API belum memberi daftar.
  final List<String> units;
  final bool isLoadingUnits;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SpcCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _Section(
            sectionKey: nameKey,
            label: 'PARAMETER NAME',
            error: GuardedErrorText(
              guard: guard,
              invalid: () => parameterNameController.text.trim().isEmpty,
              message: 'Please enter a parameter name.',
            ),
            child: TextFormField(
              controller: parameterNameController,
              focusNode: parameterNameFocus,
              enabled: enabled,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration('e.g. Outer Diameter'),
              style: _inputStyle,
            ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Section(
                    sectionKey: targetKey,
                    label: 'Target Value',
                    error: GuardedErrorText(
                      guard: guard,
                      invalid: () =>
                          double.tryParse(targetController.text.trim()) == null,
                      message: 'Please enter a valid target value.',
                    ),
                    child: TextFormField(
                      controller: targetController,
                      focusNode: targetFocus,
                      enabled: enabled,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      inputFormatters: [_numberFormatter],
                      decoration: _inputDecoration('0.00'),
                      style: _inputStyle,
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, color: AppColors.borderLight),
                Expanded(
                  child: _Section(
                    sectionKey: unitKey,
                    label: 'Unit',
                    error: GuardedErrorText(
                      guard: guard,
                      invalid: () => selectedUnit == null,
                      message: 'Please select a unit.',
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        focusColor: AppColors.filterActive.withValues(
                          alpha: 0.25,
                        ),
                        hoverColor: AppColors.filterActive,
                        highlightColor: AppColors.filterActive,
                      ),
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedUnit,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        decoration: _inputDecoration(_unitHint),
                        style: _inputStyle,
                        hint: Text(_unitHint, style: _hintStyle),
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.textSecondary,
                        ),
                        items: units
                            .map(
                              (unit) => DropdownMenuItem(
                                value: unit,
                                child: Text(unit, style: _inputStyle),
                              ),
                            )
                            .toList(),
                        onChanged: enabled ? onUnitChanged : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _Section(
                    label: 'LSL',
                    labelSuffix: '(Lower Spec Limit)',
                    child: TextFormField(
                      controller: lslController,
                      readOnly: true,
                      enabled: enabled,
                      decoration: _inputDecoration('Target - 0.05'),
                      style: _inputStyle,
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, color: AppColors.borderLight),
                Expanded(
                  child: _Section(
                    label: 'USL',
                    labelSuffix: '(Upper Spec Limit)',
                    child: TextFormField(
                      controller: uslController,
                      readOnly: true,
                      enabled: enabled,
                      decoration: _inputDecoration('Target + 0.05'),
                      style: _inputStyle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static final _numberFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'^-?\d*\.?\d*'),
  );

  static final TextStyle _inputStyle = GoogleFonts.inter(
    fontSize: 14,
    color: AppColors.primary,
  );

  static final TextStyle _hintStyle = GoogleFonts.inter(
    fontSize: 14,
    color: AppColors.textDisabled,
  );

  static InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: _hintStyle,
      isDense: true,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      contentPadding: EdgeInsets.zero,
    );
  }

  String get _unitHint => isLoadingUnits
      ? 'Loading units...'
      : units.isEmpty
          ? 'Units unavailable'
          : 'Select Unit';
}

/// Satu sel isian: label kecil di atas, field di bawahnya, lalu pesan error.
/// [sectionKey] dipakai FormGuard untuk scroll ke sel ini.
class _Section extends StatelessWidget {
  const _Section({
    this.sectionKey,
    required this.label,
    required this.child,
    this.labelSuffix,
    this.error,
  });

  final Key? sectionKey;
  final String label;
  final String? labelSuffix;
  final Widget child;
  final Widget? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: sectionKey,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.3,
                ),
              ),
              if (labelSuffix != null) ...[
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    labelSuffix!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: AppColors.textDisabled,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          child,
          if (error != null) error!,
        ],
      ),
    );
  }
}