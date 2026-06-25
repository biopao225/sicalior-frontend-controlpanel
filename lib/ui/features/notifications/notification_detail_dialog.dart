import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../../core/state/notifications_state.dart';
import '../../../core/utils/severity_style.dart';

/// Mostra il dettaglio della notifica in un popup moderno (su click).
/// All'apertura la notifica viene marcata come visualizzata.
Future<void> showNotificationDetail(
  BuildContext context,
  NotificationItem item,
) {
  // Prima visualizzazione → viewed
  context.read<NotificationsState>().markViewed(item);

  return showDialog(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _NotificationDetailDialog(itemId: item.id),
  );
}

class _NotificationDetailDialog extends StatelessWidget {
  final String itemId;
  const _NotificationDetailDialog({required this.itemId});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NotificationsState>();
    final item = state.items.firstWhere(
      (e) => e.id == itemId,
      orElse: () => state.items.first,
    );

    final style = SeverityStyle.of(item.severity);
    final theme = Theme.of(context);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: style.color, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header colorato per severità ───
            Container(
              decoration: BoxDecoration(
                color: style.color.withValues(alpha: 0.12),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(style.icon, color: style.color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.tipoNotificaDescrizione,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: style.color,
                      ),
                    ),
                  ),
                  if (item.forwarded)
                    Icon(Icons.push_pin, size: 18, color: style.color),
                ],
              ),
            ),

            // ─── Corpo ───
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Chip(label: style.label, color: style.color),
                      const SizedBox(width: 8),
                      _Chip(label: item.source, color: theme.colorScheme.primary),
                      const Spacer(),
                      if (item.created != null)
                        Text(
                          dateFmt.format(item.created!),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: Colors.grey.shade600),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    item.descrizione,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ─── Azioni ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        context.read<NotificationsState>().toggleForwarded(item),
                    icon: Icon(
                      item.forwarded
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                    ),
                    label: Text(item.forwarded
                        ? 'Annulla sospensione'
                        : 'Sospendi'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Chiudi'),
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

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
