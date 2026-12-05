import 'package:flutter/material.dart';
import 'package:audit/presentation/pages/audit_list_page.dart';
import 'package:core/core.dart';
import 'package:capa/presentation/pages/capa_list_page.dart';
import 'package:finding/presentation/pages/finding_list_page.dart';
import 'dashboard_page.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ValueListenableBuilder<int>(
        valueListenable: AppClock.revision,
        builder: (context, rev, _) {
          return IndexedStack(
            index: _currentIndex,
            children: [
              DashboardPage(
                isActive: _currentIndex == 0,
                onOpenAuditPlan: () => _selectTab(1),
                onOpenCapa: () => _selectTab(3),
              ),
              KeyedSubtree(
                key: ValueKey('AuditListPage-$rev'),
                child: AuditListPage(isActive: _currentIndex == 1),
              ),
              KeyedSubtree(
                key: ValueKey('FindingListPage-$rev'),
                child: FindingListPage(isActive: _currentIndex == 2),
              ),
              KeyedSubtree(
                key: ValueKey('CapaListPage-$rev'),
                child: CapaListPage(isActive: _currentIndex == 3),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: CustomBottomNavbar(
        currentIndex: _currentIndex,
        onTap: _selectTab,
      ),
    );
  }
}