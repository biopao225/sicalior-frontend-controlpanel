import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../core/state/notifications_state.dart';

class NotificationsFilterView extends StatelessWidget {
  const NotificationsFilterView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NotificationsState>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // SEVERITY
            _Dropdown<String?>(
              label: 'Tipologia',
              value: state.severity,
              width: 150,
              entries: const [
                MapEntry(null, 'Tutte'),
                MapEntry('ERROR', 'Error'),
                MapEntry('WARNING', 'Warning'),
                MapEntry('INFO', 'Info'),
              ],
              onChanged: state.setSeverity,
            ),

            // SORGENTE
            _Dropdown<String?>(
              label: 'Sorgente',
              value: state.source,
              width: 170,
              entries: [
                const MapEntry(null, 'Tutte'),
                ...NotificationsState.sources.map((s) => MapEntry(s, s)),
              ],
              onChanged: state.setSource,
            ),

            // TIPO NOTIFICA
            _Dropdown<int?>(
              label: 'Tipo',
              value: state.typeId,
              width: 240,
              entries: [
                const MapEntry(null, 'Tutti'),
                ...state.types.map((t) => MapEntry(t.id, t.descrizione)),
              ],
              onChanged: state.setType,
            ),

            // DATE
            _DateField(
              label: 'Da',
              value: state.dateFrom,
              onChanged: state.setDateFrom,
            ),
            _DateField(
              label: 'A',
              value: state.dateTo,
              onChanged: state.setDateTo,
            ),

            // POSTPONED (forwarded)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Solo sospese',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                Switch(
                  value: state.forwardedOnly,
                  onChanged: state.setForwardedOnly,
                ),
              ],
            ),

            // RESET
            TextButton.icon(
              onPressed: state.clearFilters,
              icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
              label: const Text('Azzera'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final double width;
  final List<MapEntry<T, String>> entries;
  final ValueChanged<T> onChanged;

  const _Dropdown({
    required this.label,
    required this.value,
    required this.width,
    required this.entries,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: entries
            .map((e) => DropdownMenuItem<T>(
                  value: e.key,
                  child: Text(e.value, overflow: TextOverflow.ellipsis),
                ))
            .toList(),
        onChanged: (v) => onChanged(v as T),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  const _DateField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(width: 6),
        OutlinedButton(
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null) onChanged(picked);
          },
          child: Text(value != null ? fmt.format(value!) : '—'),
        ),
        if (value != null)
          IconButton(
            tooltip: 'Rimuovi',
            icon: const Icon(Icons.clear, size: 16),
            onPressed: () => onChanged(null),
          ),
      ],
    );
  }
}
