import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../../core/utils/severity_style.dart';
import 'notification_detail_dialog.dart';

class NotificationsListView extends StatelessWidget {
  final List<NotificationItem> items;

  /// Offset del primo elemento (per il progressivo continuo tra le pagine).
  final int startIndex;

  const NotificationsListView({
    super.key,
    required this.items,
    this.startIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isNarrow = width < 800;

    if (items.isEmpty) {
      return const Center(child: Text('Nessuna notifica trovata'));
    }

    return isNarrow ? _mobile(context) : _desktop(context);
  }

  // ─────────────── DESKTOP ───────────────
  Widget _desktop(BuildContext context) {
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _cell('#', flex: 2, alignment: Alignment.center, style: headerStyle),
                  _cell('Sorgente', flex: 2, style: headerStyle),
                  _cell('Tipo', flex: 3, style: headerStyle),
                  _cell('Descrizione', flex: 5, style: headerStyle),
                  _cell('Data', flex: 2, alignment: Alignment.center, style: headerStyle),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: items.length,
            separatorBuilder: (_, _) => Divider(color: Colors.grey.withAlpha(38)),
            itemBuilder: (context, index) =>
                _desktopRow(context, items[index], startIndex + index + 1),
          ),
        ),
      ],
    );
  }

  Widget _desktopRow(BuildContext context, NotificationItem item, int progressive) {
    final style = SeverityStyle.of(item.severity);
    final weight = item.viewed ? FontWeight.w400 : FontWeight.w700;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => showNotificationDetail(context, item),
        child: Ink(
          decoration: BoxDecoration(
            color: style.color.withValues(alpha: item.forwarded ? 0.18 : 0.07),
            borderRadius: BorderRadius.circular(8),
            border: Border(left: BorderSide(color: style.color, width: 4)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              children: [
                // PROGRESSIVO + PIN (se sospesa)
                Expanded(
                  flex: 2,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$progressive', style: TextStyle(fontWeight: weight)),
                      if (item.forwarded) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.push_pin, size: 14, color: style.color),
                      ],
                    ],
                  ),
                ),
                _cell(item.source, flex: 2, weight: weight),
                _cell(item.tipoNotificaDescrizione, flex: 3, weight: weight),
                _cell(item.descrizione, flex: 5, weight: weight),
                _cell(_fmt(item.created),
                    flex: 2, alignment: Alignment.center, weight: weight),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────── MOBILE ───────────────
  Widget _mobile(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        final progressive = startIndex + index + 1;
        final style = SeverityStyle.of(item.severity);
        final weight = item.viewed ? FontWeight.w400 : FontWeight.w700;

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => showNotificationDetail(context, item),
          child: Ink(
            decoration: BoxDecoration(
              color: style.color.withValues(alpha: item.forwarded ? 0.18 : 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border(left: BorderSide(color: style.color, width: 4)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('#$progressive',
                          style: TextStyle(
                              fontWeight: weight, color: Colors.grey.shade700)),
                      if (item.forwarded) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.push_pin, size: 15, color: style.color),
                      ],
                      const Spacer(),
                      Text(item.source,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.grey.shade600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.tipoNotificaDescrizione,
                    style: TextStyle(fontWeight: FontWeight.w700, color: style.color),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.descrizione,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: weight),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(_fmt(item.created),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.grey.shade600)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Widget _cell(
    String text, {
    required int flex,
    Alignment alignment = Alignment.centerLeft,
    TextStyle? style,
    FontWeight? weight,
  }) {
    return Expanded(
      flex: flex,
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          textAlign:
              alignment == Alignment.center ? TextAlign.center : TextAlign.left,
          style: (style ?? const TextStyle()).copyWith(fontWeight: weight),
        ),
      ),
    );
  }

  static String _fmt(DateTime? d) {
    if (d == null) return '—';
    return DateFormat('dd/MM/yyyy').format(d);
  }
}
