import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

/// Login amministrativo: come la LoginView dell'area clienti ma collegato
/// ad [AdminAppState] e senza registrazione (gli admin sono creati su Cognito).
class AdminLoginView extends StatefulWidget {
  final VoidCallback onForgot;

  const AdminLoginView({
    super.key,
    required this.onForgot,
  });

  @override
  State<AdminLoginView> createState() => _AdminLoginViewState();
}

class _AdminLoginViewState extends State<AdminLoginView> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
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
                    "Area Amministrazione",
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),

                  TextField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: "Email o Numero di telefono",
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => adminState.clearMessage(),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: "Password",
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => adminState.clearMessage(),
                    onSubmitted: (_) => _submit(adminState),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: 200,
                    child: ElevatedButton(
                      onPressed: adminState.isLoading
                          ? null
                          : () => _submit(adminState),
                      child: const Text("Accedi"),
                    ),
                  ),
                  const SizedBox(height: 16),

                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: adminState.isLoading
                          ? const Padding(
                              key: ValueKey("loader"),
                              padding: EdgeInsets.only(bottom: 12),
                              child: SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : adminState.authMessage != null
                              ? Padding(
                                  key: const ValueKey("message"),
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: SelectableText(
                                    adminState.authMessage!.text,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: adminState.authMessage!.type ==
                                              MessageType.error
                                          ? Colors.red.shade700
                                          : Colors.green.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(key: ValueKey("empty")),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: widget.onForgot,
                    child: const Text("Password dimenticata?"),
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
    await adminState.authenticate(
      _usernameController.text.trim(),
      _passwordController.text,
    );
  }
}
