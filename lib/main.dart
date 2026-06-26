import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/state/menu_state.dart';
import 'core/state/dashboard_state.dart';
import 'core/state/notifications_state.dart';
import 'core/state/employees_state.dart';
import 'core/state/clients_state.dart';
import 'ui/shell/admin_home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();

  runApp(
    MultiProvider(
      providers: [
        // ─────────────────────────────
        // AUTH SERVICE
        // ─────────────────────────────
        Provider<AuthService>(
          create: (_) => AuthService(),
        ),

        // ─────────────────────────────
        // HTTP CLIENT
        // ─────────────────────────────
        ProxyProvider<AuthService, HttpClientWrapper>(
          update: (_, authService, _) {
            return HttpClientWrapper(
              tokenProvider: () async {
                return await SecureStorageService().getIdToken();
              },
              onRefresh: () async {
                return await authService.refreshSession();
              },
              onUnauthorized: () async {
                await SecureStorageService().clear();
              },
            );
          },
        ),

        // ─────────────────────────────
        // API SERVICE
        // ─────────────────────────────
        ProxyProvider<HttpClientWrapper, ApiService>(
          update: (_, httpClient, _) => ApiService(httpClient),
        ),

        // ─────────────────────────────
        // ADMIN APP STATE (sessione admin)
        // ─────────────────────────────
        ChangeNotifierProxyProvider<ApiService, AdminAppState>(
          create: (context) => AdminAppState(context.read<AuthService>()),
          update: (context, apiService, adminState) {
            adminState ??= AdminAppState(context.read<AuthService>());
            adminState.api = apiService;
            if (!adminState.isLoggedIn) {
              Future.microtask(() => adminState!.tryRestoreSession());
            }
            return adminState;
          },
        ),

        // ─────────────────────────────
        // APP STATE — usato SOLO come message-bus per le viste auth
        // condivise (forgot / confirm / reset). Non viene mai chiamato
        // authenticate(): l'autenticazione admin passa da AdminAppState.
        // ─────────────────────────────
        ChangeNotifierProxyProvider<ApiService, AppState>(
          create: (context) => AppState(context.read<AuthService>()),
          update: (context, apiService, appState) {
            appState ??= AppState(context.read<AuthService>());
            appState.api = apiService;
            return appState;
          },
        ),

        // ─────────────────────────────
        // MENU (navigazione via hamburger)
        // ─────────────────────────────
        ChangeNotifierProvider<MenuState>(
          create: (_) => MenuState(),
        ),

        // ─────────────────────────────
        // DASHBOARD
        // ─────────────────────────────
        ChangeNotifierProxyProvider<ApiService, DashboardState>(
          create: (_) => DashboardState(),
          update: (_, apiService, dashboardState) {
            dashboardState ??= DashboardState();
            dashboardState.api = apiService;
            return dashboardState;
          },
        ),

        // ─────────────────────────────
        // NOTIFICHE
        // ─────────────────────────────
        ChangeNotifierProxyProvider<ApiService, NotificationsState>(
          create: (_) => NotificationsState(),
          update: (_, apiService, notificationsState) {
            notificationsState ??= NotificationsState();
            notificationsState.api = apiService;
            return notificationsState;
          },
        ),

        // ─────────────────────────────
        // DIPENDENTI
        // ─────────────────────────────
        ChangeNotifierProxyProvider<ApiService, EmployeesState>(
          create: (_) => EmployeesState(),
          update: (_, apiService, employeesState) {
            employeesState ??= EmployeesState();
            employeesState.api = apiService;
            return employeesState;
          },
        ),

        // ─────────────────────────────
        // CLIENTI
        // ─────────────────────────────
        ChangeNotifierProxyProvider<ApiService, ClientsState>(
          create: (_) => ClientsState(),
          update: (_, apiService, clientsState) {
            clientsState ??= ClientsState();
            clientsState.api = apiService;
            return clientsState;
          },
        ),
      ],
      child: const AdminApp(),
    ),
  );
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: const Locale('it', 'IT'),
      supportedLocales: const [Locale('it', 'IT')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AdminHomePage(),
    );
  }
}
