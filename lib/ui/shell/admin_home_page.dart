import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../core/state/menu_state.dart';
import '../auth/admin_auth_page.dart';
import '../features/dashboard/dashboard_view.dart';
import '../features/notifications/notifications_view.dart';
import '../features/employees/employees_view.dart';
import 'admin_header_view.dart';
import 'admin_menu_drawer.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final adminState = context.watch<AdminAppState>();

    // Non autenticato → flusso di login.
    if (!adminState.isLoggedIn) {
      return const Scaffold(body: SafeArea(child: AdminAuthPage()));
    }

    final menu = context.watch<MenuState>();
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AdminMenuDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeaderWidget(),
            Divider(
              height: 1,
              thickness: 1,
              color: theme.colorScheme.primary,
            ),
            Expanded(
              child: _body(menu.current),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AdminSection section) {
    switch (section) {
      case AdminSection.dashboard:
        return const DashboardView();
      case AdminSection.notifiche:
        return const NotificationsView();
      case AdminSection.dipendenti:
        return const EmployeesView();
      case AdminSection.clienti:
        return _Placeholder(label: section.label);
    }
  }
}

class _Placeholder extends StatelessWidget {
  final String label;
  const _Placeholder({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$label — in arrivo',
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}
