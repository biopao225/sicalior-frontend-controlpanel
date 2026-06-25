import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../../core/state/notifications_state.dart';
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
    final state = context.watch<NotificationsState>();

    if (items.isEmpty) {
      return const Center(child: Text('Nessuna notifica trovata'));
    }

    return isNarrow ? _mobile(context, state) : _desktop(context, state);
  }

  // ─────────────── DESKTOP ───────────────
  Widget _desktop(BuildContext context, NotificationsState state) {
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
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  _masterHeaderCell(context, state),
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
                _desktopRow(context, state, items[index], startIndex + index + 1),
          ),
        ),
      ],
    );
  }

  /// Master checkbox (tri-state) + menu Tutti / Nessuno / Inverti.
  Widget _masterHeaderCell(BuildContext context, NotificationsState state) {
    final bool? value = (state.selectAllMatching || state.allOnPageSelected)
        ? true
        : (state.hasSelection ? null : false);

    return Expanded(
      flex: 3,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            tristate: true,
            value: value,
            side: const BorderSide(color: Colors.white, width: 2),
            fillColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? Colors.white
                  : Colors.transparent;
            }),
            checkColor: ThemeConfig.primarySoft,
            onChanged: (_) =>
                value == true ? state.selectNone() : state.selectAllOnPage(),
          ),
          PopupMenuButton<String>(
            tooltip: 'Selezione',
            icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
            onSelected: (v) {
              switch (v) {
                case 'all':
                  state.selectAllOnPage();
                case 'none':
                  state.selectNone();
                case 'invert':
                  state.invertOnPage();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'all', child: Text('Tutti')),
              PopupMenuItem(value: 'none', child: Text('Nessuno')),
              PopupMenuItem(value: 'invert', child: Text('Inverti')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _desktopRow(
    BuildContext context,
    NotificationsState state,
    NotificationItem item,
    int progressive,
  ) {
    final style = SeverityStyle.of(item.severity);
    final weight = item.viewed ? FontWeight.w400 : FontWeight.w700;
    final selected = state.isSelected(item.id);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => showNotificationDetail(context, item),
        child: Ink(
          decoration: BoxDecoration(
            color: selected
                ? style.color.withValues(alpha: 0.22)
                : style.color.withValues(alpha: item.forwarded ? 0.14 : 0.07),
            borderRadius: BorderRadius.circular(8),
            border: Border(left: BorderSide(color: style.color, width: 4)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Row(
              children: [
                // CHECKBOX + PROGRESSIVO + PIN
                Expanded(
                  flex: 3,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: selected,
                        onChanged: (_) => state.toggleSelect(item.id),
                      ),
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
  Widget _mobile(BuildContext context, NotificationsState state) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        final progressive = startIndex + index + 1;
        final style = SeverityStyle.of(item.severity);
        final weight = item.viewed ? FontWeight.w400 : FontWeight.w700;
        final selected = state.isSelected(item.id);

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => showNotificationDetail(context, item),
          child: Ink(
            decoration: BoxDecoration(
              color: selected
                  ? style.color.withValues(alpha: 0.22)
                  : style.color.withValues(alpha: item.forwarded ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border(left: BorderSide(color: style.color, width: 4)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: selected,
                        onChanged: (_) => state.toggleSelect(item.id),
                      ),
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
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.tipoNotificaDescrizione,
                          style: TextStyle(
                              fontWeight: FontWeight.w700, color: style.color),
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
