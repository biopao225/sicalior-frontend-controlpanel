import 'package:flutter/material.dart';

/// Sezioni del pannello amministrativo, raggiungibili dal menu hamburger.
enum AdminSection {
  dashboard,
  notifiche,
  clienti,
  dipendenti,
}

extension AdminSectionInfo on AdminSection {
  String get label {
    switch (this) {
      case AdminSection.dashboard:
        return 'Dashboard';
      case AdminSection.notifiche:
        return 'Gestione notifiche';
      case AdminSection.clienti:
        return 'Gestione clienti';
      case AdminSection.dipendenti:
        return 'Gestione dipendenti';
    }
  }

  IconData get icon {
    switch (this) {
      case AdminSection.dashboard:
        return Icons.dashboard_outlined;
      case AdminSection.notifiche:
        return Icons.notifications_outlined;
      case AdminSection.clienti:
        return Icons.people_outline;
      case AdminSection.dipendenti:
        return Icons.badge_outlined;
    }
  }

  /// Sezioni attualmente implementate.
  bool get enabled =>
      this == AdminSection.dashboard ||
      this == AdminSection.notifiche ||
      this == AdminSection.dipendenti;
}

/// Gestisce la sezione corrente selezionata dal menu.
class MenuState extends ChangeNotifier {
  AdminSection _current = AdminSection.dashboard;

  AdminSection get current => _current;

  void select(AdminSection section) {
    if (!section.enabled || section == _current) return;
    _current = section;
    notifyListeners();
  }

  /// Riporta alla vista iniziale (post-login / post-logout).
  void reset() {
    _current = AdminSection.dashboard;
    notifyListeners();
  }
}
