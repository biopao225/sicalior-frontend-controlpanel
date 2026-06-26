import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/clients_state.dart';
import 'clients_stats_view.dart';
import 'clients_list_view.dart';

class ClientsView extends StatefulWidget {
  const ClientsView({super.key});

  @override
  State<ClientsView> createState() => _ClientsViewState();
}

class _ClientsViewState extends State<ClientsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClientsState>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final view = context.watch<ClientsState>().view;
    return view == ClientsViewMode.stats
        ? const ClientsStatsView()
        : const ClientsListView();
  }
}
