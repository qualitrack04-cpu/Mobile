import 'package:core/core.dart';
import 'package:core_services/core_services.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/upcoming_audit_item.dart';
import 'upcoming_audit_row.dart';

/// Kalender bulanan audit. Titik di bawah tanggal = departemen yang punya
/// audit pada hari itu. Tap tanggal untuk melihat daftar audit-nya.
class AuditCalendarCard extends StatefulWidget {
  const AuditCalendarCard({
    super.key,
    required this.month,
    required this.schedule,
    required this.onMonthChanged,
    required this.onAuditTap,
  });

  /// Bulan yang ditampilkan (hanya year & month yang dipakai).
  final DateTime month;

  /// Null = data bulan ini sedang dimuat.
  final AuditScheduleResponse? schedule;

  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<UpcomingAuditItem> onAuditTap;

  @override
  State<AuditCalendarCard> createState() => _AuditCalendarCardState();
}

class _AuditCalendarCardState extends State<AuditCalendarCard> {
  int? _selectedDay;

  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];
  static const _weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  @override
  void didUpdateWidget(covariant AuditCalendarCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month.year != widget.month.year ||
        oldWidget.month.month != widget.month.month) {
      _selectedDay = null;
    }
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return now.year == widget.month.year && now.month == widget.month.month;
  }

  int? get _activeDay => _selectedDay ?? (_isCurrentMonth ? DateTime.now().day : null);

  List<ScheduleDepartment> _departmentsOn(int day) {
    final schedule = widget.schedule;
    if (schedule == null) return const [];
    for (final d in schedule.data) {
      if (d.day == day) return d.departments;
    }
    return const [];
  }

  void _shiftMonth(int delta) {
    widget.onMonthChanged(DateTime(widget.month.year, widget.month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeDay;
    final items = active == null
        ? <UpcomingAuditItem>[]
        : _departmentsOn(active)
            .map((d) => UpcomingAuditItem(
                  scheduleId: d.scheduleId,
                  title: d.planTitle,
                  department: DepartmentStyle.normalize(d.department),
                  rawDepartment: d.department,
                  standard: d.standard,
                  auditorName: d.auditorName,
                  date: DateTime(widget.month.year, widget.month.month, active),
                ))
            .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 14),
          _buildWeekdays(),
          const SizedBox(height: 6),
          _buildGrid(active),
          if (widget.schedule == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          const Divider(height: 24, color: Color(0xFFF0F2F5)),
          if (active != null) ...[
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No audits on this date',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textDisabled,
                  ),
                ),
              )
            else
              for (final item in items)
                UpcomingAuditRow(audit: item, onTap: () => widget.onAuditTap(item)),
          ],
          const SizedBox(height: 8),
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: _monthNames[widget.month.month - 1],
                  style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                TextSpan(
                  text: '  ${widget.month.year}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryLight,
                  ),
                ),
              ],
            ),
          ),
        ),
        _ArrowButton(icon: Icons.chevron_left, onTap: () => _shiftMonth(-1)),
        _ArrowButton(icon: Icons.chevron_right, onTap: () => _shiftMonth(1)),
      ],
    );
  }

  Widget _buildWeekdays() {
    return Row(
      children: [
        for (final w in _weekdays)
          Expanded(
            child: Center(
              child: Text(
                w,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDisabled,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGrid(int? active) {
    final year = widget.month.year;
    final month = widget.month.month;
    final leading = DateTime(year, month, 1).weekday - 1; // Senin = 0
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final cellCount = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final now = DateTime.now();

    final rows = <Widget>[];
    for (var start = 0; start < cellCount; start += 7) {
      rows.add(
        Row(
          children: [
            for (var i = start; i < start + 7; i++)
              Expanded(
                child: () {
                  final day = i - leading + 1;
                  if (day < 1 || day > daysInMonth) {
                    return const SizedBox(height: 46);
                  }
                  return _DayCell(
                    day: day,
                    isSelected: day == active,
                    isToday: now.year == year &&
                        now.month == month &&
                        now.day == day,
                    colors: _departmentsOn(day)
                        .map((d) => DepartmentStyle.colorOf(d.department))
                        .toSet()
                        .take(3)
                        .toList(),
                    onTap: () => setState(() => _selectedDay = day),
                  );
                }(),
              ),
          ],
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildLegend() {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final name in DepartmentStyle.standard)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: DepartmentStyle.colorOf(name),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                name.toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 22, color: AppColors.primary),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isSelected,
    required this.isToday,
    required this.colors,
    required this.onTap,
  });

  final int day;
  final bool isSelected;
  final bool isToday;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 46,
        child: Center(
          child: Container(
            width: 38,
            height: 42,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isToday && !isSelected
                  ? Border.all(color: AppColors.primary, width: 1.2)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$day',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.primary,
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 4,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final c in colors)
                        Container(
                          width: 4,
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}