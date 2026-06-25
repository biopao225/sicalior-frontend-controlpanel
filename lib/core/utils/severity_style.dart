import 'package:flutter/material.dart';
import 'package:frontend_shared/frontend_shared.dart';

/// Stile (colore, icona, etichetta) associato alla severità di una notifica.
class SeverityStyle {
  final Color color;
  final IconData icon;
  final String label;

  const SeverityStyle(this.color, this.icon, this.label);

  static SeverityStyle of(NotificationSeverityLevel severity) {
    switch (severity) {
      case NotificationSeverityLevel.error:
        return SeverityStyle(Colors.red.shade700, Icons.error_outline, 'Error');
      case NotificationSeverityLevel.warning:
        return SeverityStyle(
            Colors.orange.shade800, Icons.warning_amber_outlined, 'Warning');
      case NotificationSeverityLevel.info:
        return SeverityStyle(
            Colors.blue.shade700, Icons.info_outline, 'Info');
      case NotificationSeverityLevel.unknown:
        return SeverityStyle(Colors.grey.shade600, Icons.help_outline, '—');
    }
  }
}
