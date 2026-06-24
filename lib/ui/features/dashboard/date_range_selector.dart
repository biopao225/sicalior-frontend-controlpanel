import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../core/state/dashboard_state.dart';
import '../../../core/utils/date_ranges.dart';

/// Selettore parametrico del periodo per le statistiche della dashboard.
class DateRangeSelector extends StatelessWidget {
  const DateRangeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardState>();
    final range = state.range;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // ─── Preset ───
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<DateRangePreset>(
                initialValue: state.preset,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Periodo',
                ),
                items: DateRangePreset.values
                    .map(
                      (p) => DropdownMenuItem(
                        value: p,
                        child: Text(p.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: state.isLoading
                    ? null
                    : (preset) {
                        if (preset == null) return;
                        if (preset.requiresAnchor) {
                          _pickAnchor(context, state, preset);
                        } else {
                          state.setPreset(preset);
                        }
                      },
              ),
            ),

            // ─── Eventuale scelta data specifica ───
            if (state.preset.requiresAnchor)
              OutlinedButton.icon(
                onPressed: state.isLoading
                    ? null
                    : () => _pickAnchor(context, state, state.preset),
                icon: const Icon(Icons.event),
                label: Text(
                  state.anchor != null
                      ? DateFormat('dd/MM/yyyy').format(state.anchor!)
                      : 'Scegli data',
                ),
              ),

            // ─── Intervallo risolto ───
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.date_range, size: 18),
                const SizedBox(width: 6),
                Text(
                  range.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAnchor(
    BuildContext context,
    DashboardState state,
    DateRangePreset preset,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: state.anchor ?? now,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Seleziona una data del periodo',
    );

    if (picked != null) {
      await state.setPreset(preset, anchor: picked);
    } else if (state.preset != preset) {
      // L'utente ha cambiato preset ma annullato la scelta: applica comunque
      // il preset con anchor di default (oggi).
      await state.setPreset(preset, anchor: state.anchor);
    }
  }
}
