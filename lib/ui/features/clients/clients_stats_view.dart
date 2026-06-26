import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../core/state/clients_state.dart';
import '../../../core/utils/date_ranges.dart';

class ClientsStatsView extends StatelessWidget {
  const ClientsStatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ClientsState>();
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Statistiche clienti', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        _DateSelector(state: state),
        const SizedBox(height: 8),
        if (state.statsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.statsError != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: SelectableText('Errore: ${state.statsError}',
                  style: TextStyle(color: Colors.red.shade700)),
            ),
          )
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _StatCard(
                label: 'Creati',
                value: state.stats.creati,
                icon: Icons.person_add_alt,
                color: theme.colorScheme.primary,
                onTap: () => state.openListFromStat(ClientScope.creati),
              ),
              _StatCard(
                label: 'Modificati',
                value: state.stats.modificati,
                icon: Icons.edit_note,
                color: theme.colorScheme.secondary,
                onTap: () => state.openListFromStat(ClientScope.modificati),
              ),
              _StatCard(
                label: 'Email disabilitata',
                value: state.stats.disabilitatiEmail,
                icon: Icons.unsubscribe_outlined,
                color: Colors.orange.shade800,
                onTap: () => state.openListFromStat(ClientScope.disabilitatiEmail),
              ),
              _StatCard(
                label: 'Accesso disabilitato',
                value: state.stats.disabilitatiAccesso,
                icon: Icons.lock_outline,
                color: Colors.red.shade700,
                onTap: () => state.openListFromStat(ClientScope.disabilitatiAccesso),
              ),
            ],
          ),
        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: state.openFullList,
            icon: const Icon(Icons.list_alt),
            label: const Text('Vai all\'elenco completo'),
          ),
        ),
      ],
    );
  }
}

class _DateSelector extends StatelessWidget {
  final ClientsState state;
  const _DateSelector({required this.state});

  @override
  Widget build(BuildContext context) {
    final range = state.statsRange;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<DateRangePreset>(
                initialValue: state.preset,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Periodo'),
                items: DateRangePreset.values
                    .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(p.label, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: state.statsLoading
                    ? null
                    : (p) {
                        if (p == null) return;
                        if (p.requiresAnchor) {
                          _pickAnchor(context, p);
                        } else {
                          state.setPreset(p);
                        }
                      },
              ),
            ),
            if (state.preset.requiresAnchor)
              OutlinedButton.icon(
                onPressed: state.statsLoading
                    ? null
                    : () => _pickAnchor(context, state.preset),
                icon: const Icon(Icons.event),
                label: Text(state.anchor != null
                    ? DateFormat('dd/MM/yyyy').format(state.anchor!)
                    : 'Scegli data'),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.date_range, size: 18),
                const SizedBox(width: 6),
                Text(range.label,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAnchor(BuildContext context, DateRangePreset preset) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: state.anchor ?? now,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      await state.setPreset(preset, anchor: picked);
    } else if (state.preset != preset) {
      await state.setPreset(preset, anchor: state.anchor);
    }
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 190,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          color: color, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('$value',
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.bold, fontSize: 26)),
                Icon(Icons.chevron_right, color: color.withValues(alpha: 0.7)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
