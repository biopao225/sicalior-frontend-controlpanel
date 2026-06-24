import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

import 'admin_login_view.dart';
import 'admin_set_password_view.dart';

enum _AdminAuthView { login, forgot, reset }

/// Flusso di autenticazione del pannello admin: login (AdminAppState),
/// primo accesso con nuova password (FORCE_CHANGE_PASSWORD) e recupero
/// password (viste condivise, AppState come message-bus).
///
/// Nessuna registrazione né conferma email: gli admin sono creati e già
/// confermati su console AWS Cognito.
class AdminAuthPage extends StatefulWidget {
  const AdminAuthPage({super.key});

  @override
  State<AdminAuthPage> createState() => _AdminAuthPageState();
}

class _AdminAuthPageState extends State<AdminAuthPage> {
  _AdminAuthView _view = _AdminAuthView.login;
  String? _usernameForReset;

  void _setView(_AdminAuthView view, {bool clearMessages = true}) {
    if (clearMessages) {
      context.read<AppState>().clearMessage();
      context.read<AdminAppState>().clearMessage();
    }
    setState(() => _view = view);
  }

  void _goLogin() => _setView(_AdminAuthView.login);

  void _goForgot() => _setView(_AdminAuthView.forgot);

  void _goReset(String username) {
    _usernameForReset = username;
    _setView(_AdminAuthView.reset);
  }

  @override
  Widget build(BuildContext context) {
    // Primo accesso: la sfida nuova password ha la precedenza su ogni vista.
    final adminState = context.watch<AdminAppState>();
    if (adminState.needsNewPassword) {
      return const AdminSetPasswordView();
    }

    switch (_view) {
      case _AdminAuthView.login:
        return AdminLoginView(onForgot: _goForgot);

      case _AdminAuthView.forgot:
        return ForgotView(
          onCodeSent: _goReset,
          onLogin: _goLogin,
        );

      case _AdminAuthView.reset:
        return ResetView(
          username: _usernameForReset ?? '',
          onCompleted: () {
            context.read<AppState>().setMessage(
                  "Password aggiornata con successo",
                  MessageType.success,
                );
            _setView(_AdminAuthView.login, clearMessages: false);
          },
          onLogin: _goLogin,
        );
    }
  }
}
