import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../../../core/state/dashboard_state.dart';
import 'date_range_selector.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardState>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardState>();

    return RefreshIndicator(
      onRefresh: () => context.read<DashboardState>().load(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Statistiche di importazione',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),

          const DateRangeSelector(),
          const SizedBox(height: 8),

          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: SelectableText(
                  'Errore: ${state.error}',
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
            )
          else ...[
            _SourceBlock(
              title: 'Documenti',
              icon: Icons.description_outlined,
              stats: state.stats.documenti,
            ),
            const SizedBox(height: 16),
            _SourceBlock(
              title: 'Richiami',
              icon: Icons.campaign_outlined,
              stats: state.stats.richiami,
            ),
          ],
        ],
      ),
    );
  }
}

/// Blocco statistiche per una sorgente (documenti / richiami).
class _SourceBlock extends StatelessWidget {
  final String title;
  final IconData icon;
  final SourceStats stats;

  const _SourceBlock({
    required this.title,
    required this.icon,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(title, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatCard(
                  label: 'Caricati',
                  value: stats.caricati,
                  color: theme.colorScheme.primary,
                  icon: Icons.cloud_done_outlined,
                ),
                _StatCard(
                  label: 'Scartati',
                  value: stats.scartati,
                  color: Colors.grey.shade700,
                  icon: Icons.block,
                ),
                _StatCard(
                  label: 'Error',
                  value: stats.error,
                  color: Colors.red.shade700,
                  icon: Icons.error_outline,
                ),
                _StatCard(
                  label: 'Warning',
                  value: stats.warning,
                  color: Colors.orange.shade800,
                  icon: Icons.warning_amber_outlined,
                ),
                _StatCard(
                  label: 'Info',
                  value: stats.info,
                  color: theme.colorScheme.secondary,
                  icon: Icons.info_outline,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 130,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          ),
        ],
      ),
    );
  }
}
