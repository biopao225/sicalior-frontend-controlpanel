import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/state/menu_state.dart';

/// Menu di navigazione (hamburger). Unica via di navigazione tra le gestioni.
class AdminMenuDrawer extends StatelessWidget {
  const AdminMenuDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuState>();
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              color: theme.colorScheme.primary,
              child: const Text(
                'Gestioni',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                children: AdminSection.values.map((section) {
                  final selected = section == menu.current;
                  return ListTile(
                    leading: Icon(section.icon),
                    title: Text(section.label),
                    selected: selected,
                    enabled: section.enabled,
                    trailing: section.enabled
                        ? null
                        : const Text(
                            'presto',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                    onTap: section.enabled
                        ? () {
                            menu.select(section);
                            Navigator.of(context).pop();
                          }
                        : null,
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
