import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../../core/state/employees_state.dart';

class EmployeesView extends StatefulWidget {
  const EmployeesView({super.key});

  @override
  State<EmployeesView> createState() => _EmployeesViewState();
}

class _EmployeesViewState extends State<EmployeesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EmployeesState>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EmployeesState>();
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: theme.colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Gestione dipendenti',
                style: theme.textTheme.headlineSmall),
          ),
        ),
        Divider(height: 1, thickness: 1, color: theme.colorScheme.primary),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.error != null
                  ? Center(
                      child: SelectableText('Errore: ${state.error}',
                          style: TextStyle(color: Colors.red.shade700)),
                    )
                  : _list(context, state),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, EmployeesState state) {
    if (state.items.isEmpty) {
      return const Center(child: Text('Nessun dipendente trovato'));
    }

    final headerStyle =
        const TextStyle(fontWeight: FontWeight.w600, color: Colors.white);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13),
          child: Container(
            decoration: BoxDecoration(
              color: ThemeConfig.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(flex: 2, child: Text('Codice', style: headerStyle)),
                  Expanded(flex: 5, child: Text('Nome', style: headerStyle)),
                  Expanded(flex: 3, child: Text('Ruolo', style: headerStyle)),
                  const SizedBox(width: 40),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: state.items.length,
            separatorBuilder: (_, _) => Divider(color: Colors.grey.withAlpha(38)),
            itemBuilder: (context, index) =>
                _row(context, state, state.items[index]),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, EmployeesState state, Employee e) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _editName(context, state, e),
        child: Ink(
          decoration: BoxDecoration(
            color: ThemeConfig.primarySoft.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
            border: const Border(
              left: BorderSide(color: ThemeConfig.primarySoft, width: 4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(e.codice,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  flex: 5,
                  child: Text(e.nome, overflow: TextOverflow.ellipsis),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    e.ruolo,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ),
                const Icon(Icons.edit_outlined, size: 18),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editName(
      BuildContext context, EmployeesState state, Employee e) async {
    final controller = TextEditingController(text: e.nome);

    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Modifica nome — ${e.codice}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nome'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Salva'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      await state.updateName(e, newName);
    }
  }
}
