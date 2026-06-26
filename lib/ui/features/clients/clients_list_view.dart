import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../../core/state/clients_state.dart';
import 'client_detail_dialog.dart';

class ClientsListView extends StatefulWidget {
  const ClientsListView({super.key});

  @override
  State<ClientsListView> createState() => _ClientsListViewState();
}

class _ClientsListViewState extends State<ClientsListView> {
  final _searchController = TextEditingController();

  static const _fieldLabels = {
    'codice': 'Codice',
    'ragsoc': 'Ragione sociale',
    'cap': 'CAP',
    'localita': 'Località',
    'prov': 'Provincia',
    'email': 'Email',
    'telefono': 'Telefono',
    'partitaiva': 'Partita IVA',
    'codfiscale': 'Codice fiscale',
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ClientsState>();
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Barra filtri (fissa, opaca) ──
        Material(
          color: theme.colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Torna alle statistiche',
                      icon: const Icon(Icons.arrow_back),
                      onPressed: state.backToStats,
                    ),
                    Text('Elenco clienti',
                        style: theme.textTheme.titleLarge),
                    const SizedBox(width: 12),
                    if (state.scope != null)
                      Chip(
                        label: Text(state.scopeLabel!),
                        onDeleted: state.clearScope,
                        deleteIcon: const Icon(Icons.close, size: 16),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 200,
                      child: DropdownButtonFormField<String>(
                        initialValue: state.filterField,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Filtra per'),
                        items: ClientsState.filterFields
                            .map((f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(_fieldLabels[f] ?? f),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) state.setFilterField(v);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 260,
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          labelText: 'Contiene…',
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: () =>
                                state.setFilterValue(_searchController.text.trim()),
                          ),
                        ),
                        onSubmitted: (v) => state.setFilterValue(v.trim()),
                      ),
                    ),
                    if (state.filterValue.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          _searchController.clear();
                          state.setFilterValue('');
                        },
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                        label: const Text('Azzera'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: theme.colorScheme.primary),

        Expanded(
          child: state.listLoading
              ? const Center(child: CircularProgressIndicator())
              : state.listError != null
                  ? Center(
                      child: SelectableText('Errore: ${state.listError}',
                          style: TextStyle(color: Colors.red.shade700)),
                    )
                  : _table(context, state),
        ),
        _PaginationBar(state: state),
      ],
    );
  }

  Widget _table(BuildContext context, ClientsState state) {
    if (state.items.isEmpty) {
      return const Center(child: Text('Nessun cliente trovato'));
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
                  Expanded(flex: 4, child: Text('Rag. sociale', style: headerStyle)),
                  Expanded(flex: 4, child: Text('Email', style: headerStyle)),
                  Expanded(flex: 2, child: Text('Telefono', style: headerStyle)),
                  Expanded(flex: 2, child: Text('Creato', style: headerStyle)),
                  Expanded(flex: 2, child: Text('Modificato', style: headerStyle)),
                  const SizedBox(width: 140, child: Text('Comandi',
                      style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white))),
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
            itemBuilder: (context, index) => _row(context, state, state.items[index]),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, ClientsState state, ClientListItem c) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Ink(
        decoration: BoxDecoration(
          color: ThemeConfig.primarySoft.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: const Border(
            left: BorderSide(color: ThemeConfig.primarySoft, width: 4),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Row(
            children: [
              Expanded(flex: 2, child: Text(c.codice,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
              Expanded(flex: 4, child: Text(c.ragsoc, overflow: TextOverflow.ellipsis)),
              Expanded(flex: 4, child: Text(c.email, overflow: TextOverflow.ellipsis)),
              Expanded(flex: 2, child: Text(c.telefono, overflow: TextOverflow.ellipsis)),
              Expanded(flex: 2, child: Text(_fmt(c.created))),
              Expanded(flex: 2, child: Text(_fmt(c.modified))),
              SizedBox(width: 140, child: _commands(context, state, c)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _commands(BuildContext context, ClientsState state, ClientListItem c) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        // 1) Dettaglio
        IconButton(
          tooltip: 'Scheda cliente',
          icon: const Icon(Icons.badge_outlined, size: 20),
          onPressed: () => showClientDetail(context, c.codice),
        ),
        // 2) Toggle invio email
        IconButton(
          tooltip: c.emailDisabled
              ? 'Email disabilitata — riabilita invio'
              : 'Email attiva — disabilita invio',
          icon: Icon(
            c.emailDisabled ? Icons.unsubscribe : Icons.email_outlined,
            size: 20,
            color: c.emailDisabled ? Colors.orange.shade800 : Colors.green.shade700,
          ),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final wasDisabled = c.emailDisabled;
            final err = await state.toggleEmail(c);
            _feedback(messenger, err,
                ok: wasDisabled ? 'Invio email riabilitato' : 'Invio email disabilitato');
          },
        ),
        // 3) Toggle accesso
        IconButton(
          tooltip: _accessTooltip(c.accessStatus),
          icon: Icon(
            _accessIcon(c.accessStatus),
            size: 20,
            color: _accessColor(c.accessStatus),
          ),
          onPressed: c.accessStatus == ClientAccessStatus.none
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final wasDisabled = c.accessStatus == ClientAccessStatus.disabled;
                  final err = await state.toggleAccess(c);
                  _feedback(messenger, err,
                      ok: wasDisabled ? 'Accesso riabilitato' : 'Accesso disabilitato');
                },
        ),
      ],
    );
  }

  void _feedback(ScaffoldMessengerState messenger, String? err,
      {required String ok}) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(err ?? ok),
        backgroundColor: err != null ? Colors.red.shade700 : null,
      ),
    );
  }

  static IconData _accessIcon(ClientAccessStatus s) {
    switch (s) {
      case ClientAccessStatus.active:
        return Icons.lock_open;
      case ClientAccessStatus.disabled:
        return Icons.lock;
      case ClientAccessStatus.none:
        return Icons.person_off_outlined;
    }
  }

  static Color _accessColor(ClientAccessStatus s) {
    switch (s) {
      case ClientAccessStatus.active:
        return Colors.green.shade700;
      case ClientAccessStatus.disabled:
        return Colors.red.shade700;
      case ClientAccessStatus.none:
        return Colors.grey;
    }
  }

  static String _accessTooltip(ClientAccessStatus s) {
    switch (s) {
      case ClientAccessStatus.active:
        return 'Accesso attivo — disabilita';
      case ClientAccessStatus.disabled:
        return 'Accesso disabilitato — riabilita';
      case ClientAccessStatus.none:
        return 'Nessun utente registrato';
    }
  }

  static String _fmt(DateTime? d) =>
      d == null ? '—' : DateFormat('dd/MM/yyyy').format(d);
}

class _PaginationBar extends StatelessWidget {
  final ClientsState state;
  const _PaginationBar({required this.state});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Per pagina:'),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: state.perPage,
                    underline: const SizedBox.shrink(),
                    items: ClientsState.perPageOptions
                        .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) state.setPerPage(v);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Text('${state.totalRows} clienti',
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Prima',
                    icon: const Icon(Icons.first_page),
                    onPressed: state.page > 1 ? () => state.setPage(1) : null,
                  ),
                  IconButton(
                    tooltip: 'Precedente',
                    icon: const Icon(Icons.chevron_left),
                    onPressed:
                        state.page > 1 ? () => state.setPage(state.page - 1) : null,
                  ),
                  Text('${state.page} / ${state.totalPages}'),
                  IconButton(
                    tooltip: 'Successiva',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: state.page < state.totalPages
                        ? () => state.setPage(state.page + 1)
                        : null,
                  ),
                  IconButton(
                    tooltip: 'Ultima',
                    icon: const Icon(Icons.last_page),
                    onPressed: state.page < state.totalPages
                        ? () => state.setPage(state.totalPages)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
