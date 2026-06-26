import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../core/state/menu_state.dart';
import '../../core/state/dashboard_state.dart';
import '../../core/state/notifications_state.dart';
import '../../core/state/employees_state.dart';
import '../../core/state/clients_state.dart';

/// Header del pannello admin: pulsante menu (hamburger) a sinistra, logo
/// centrale, identità utente + logout a destra.
class AdminHeaderWidget extends StatelessWidget {
  const AdminHeaderWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final adminState = context.watch<AdminAppState>();
    final theme = Theme.of(context);

    return Material(
      elevation: 1,
      color: theme.colorScheme.primary,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              // ─── LATO SX: menu hamburger ───
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Builder(
                    builder: (context) => IconButton(
                      tooltip: 'Menu',
                      icon: const Icon(Icons.menu, color: Colors.white),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                ),
              ),

              // ─── LOGO (larghezza naturale → centrato sulla pagina) ───
              Image.asset(
                'assets/images/logo_aziendale.png',
                height: 44,
                fit: BoxFit.contain,
              ),

              // ─── LATO DX: utente + logout (stessa flex del sx) ───
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (adminState.cognitoUsername != null)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Text(
                            adminState.cognitoUsername!,
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Esci',
                      icon: const Icon(Icons.logout, color: Colors.white),
                      onPressed: () {
                        context.read<DashboardState>().reset();
                        context.read<NotificationsState>().reset();
                        context.read<EmployeesState>().reset();
                        context.read<ClientsState>().reset();
                        context.read<MenuState>().reset();
                        context.read<AdminAppState>().logout();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
