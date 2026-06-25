import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/notifications_state.dart';

/// Barra azioni di massa (stile Gmail): compare quando c'è una selezione.
/// Permette di segnare le notifiche selezionate come lette / non lette e di
/// estendere la selezione a tutte quelle che corrispondono ai filtri.
class NotificationsSelectionBar extends StatelessWidget {
  const NotificationsSelectionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NotificationsState>();
    if (!state.hasSelection) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.primary.withValues(alpha: 0.10),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Text(
                  '${state.selectionCount} selezionate',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 16),
                TextButton.icon(
                  onPressed: state.isLoading
                      ? null
                      : () => state.setSelectedViewed(true),
                  icon: const Icon(Icons.mark_email_read_outlined, size: 18),
                  label: const Text('Segna lette'),
                ),
                TextButton.icon(
                  onPressed: state.isLoading
                      ? null
                      : () => state.setSelectedViewed(false),
                  icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
                  label: const Text('Segna non lette'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: state.selectNone,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Annulla'),
                ),
              ],
            ),
          ),

          // Banner "seleziona tutte le N" / "tutte selezionate"
          if (state.canSelectAllMatching || state.selectAllMatching)
            Container(
              width: double.infinity,
              color: theme.colorScheme.primary.withValues(alpha: 0.06),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: state.selectAllMatching
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Tutte le ${state.totalRows} notifiche che corrispondono ai filtri sono selezionate.',
                          style: const TextStyle(fontSize: 13),
                        ),
                        TextButton(
                          onPressed: state.selectNone,
                          child: const Text('Annulla selezione'),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Selezionate le ${state.items.length} di questa pagina.',
                          style: const TextStyle(fontSize: 13),
                        ),
                        TextButton(
                          onPressed: state.selectAllMatchingFilter,
                          child: Text(
                              'Seleziona tutte le ${state.totalRows}'),
                        ),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}
