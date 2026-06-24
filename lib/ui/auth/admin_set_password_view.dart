import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

/// Primo accesso: l'utente (creato su console AWS con FORCE_CHANGE_PASSWORD)
/// deve impostare una password definitiva per completare l'autenticazione.
class AdminSetPasswordView extends StatefulWidget {
  const AdminSetPasswordView({super.key});

  @override
  State<AdminSetPasswordView> createState() => _AdminSetPasswordViewState();
}

class _AdminSetPasswordViewState extends State<AdminSetPasswordView> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  String? _localError;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adminState = context.watch<AdminAppState>();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Imposta nuova password",
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Primo accesso: scegli una password definitiva.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 24),

                  TextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: "Nuova password",
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    obscureText: _obscure,
                    onChanged: (_) {
                      _localError = null;
                      adminState.clearMessage();
                    },
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: _confirmController,
                    decoration: const InputDecoration(
                      labelText: "Conferma password",
                    ),
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      _localError = null;
                      adminState.clearMessage();
                    },
                    onSubmitted: (_) => _submit(adminState),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: 220,
                    child: ElevatedButton(
                      onPressed: adminState.isLoading
                          ? null
                          : () => _submit(adminState),
                      child: const Text("Conferma"),
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (adminState.isLoading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (_localError != null ||
                      adminState.authMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SelectableText(
                        _localError ?? adminState.authMessage!.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                  TextButton(
                    onPressed: adminState.isLoading
                        ? null
                        : adminState.cancelNewPassword,
                    child: const Text("Annulla"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(AdminAppState adminState) async {
    final pwd = _passwordController.text;
    final confirm = _confirmController.text;

    if (pwd.isEmpty) {
      setState(() => _localError = "Inserisci una password");
      return;
    }
    if (pwd != confirm) {
      setState(() => _localError = "Le password non coincidono");
      return;
    }

    setState(() => _localError = null);
    await adminState.completeNewPassword(pwd);
  }
}
