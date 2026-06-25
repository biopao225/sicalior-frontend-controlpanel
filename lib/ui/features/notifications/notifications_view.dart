import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/notifications_state.dart';
import 'notifications_filter_view.dart';
import 'notifications_list_view.dart';
import 'notifications_selection_bar.dart';

class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationsState>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NotificationsState>();

    final theme = Theme.of(context);

    return Column(
      // stretch → la fascia filtri opaca copre tutta la larghezza (anche i lati)
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sezione filtri FISSA con sfondo opaco + divider: evita che la lista
        // sottostante "trapeli" dietro i filtri durante lo scroll/overscroll
        // (stessa tecnica usata nell'area clienti).
        Material(
          color: theme.colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Gestione notifiche',
                    style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                const NotificationsFilterView(),
              ],
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: theme.colorScheme.primary),

        // Barra azioni di massa (compare quando c'è una selezione)
        const NotificationsSelectionBar(),

        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.error != null
                  ? Center(
                      child: SelectableText(
                        'Errore: ${state.error}',
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    )
                  : NotificationsListView(
                      items: state.items,
                      startIndex: (state.page - 1) * state.perPage,
                    ),
        ),
        _PaginationBar(state: state),
      ],
    );
  }
}

class _PaginationBar extends StatelessWidget {
  final NotificationsState state;
  const _PaginationBar({required this.state});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            // SX: righe per pagina
            Expanded(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Per pagina:'),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: state.perPage,
                    underline: const SizedBox.shrink(),
                    items: NotificationsState.perPageOptions
                        .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) state.setPerPage(v);
                    },
                  ),
                ],
              ),
            ),

            // CENTRO: totale notifiche
            Expanded(
              child: Center(
                child: Text(
                  '${state.totalRows} notifiche',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),

            // DX: navigazione pagine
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
                    onPressed: state.page > 1
                        ? () => state.setPage(state.page - 1)
                        : null,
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
