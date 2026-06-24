import 'package:flutter/material.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../utils/date_ranges.dart';

/// Stato della dashboard amministrativa: gestisce il range data selezionato
/// e il caricamento delle statistiche di importazione.
class DashboardState extends ChangeNotifier {
  ApiService? _api;
  set api(ApiService value) => _api = value;

  // ─────────────────────────────
  // RANGE DATA
  // ─────────────────────────────
  DateRangePreset _preset = DateRangePreset.meseInCorso;
  DateTime? _anchor;

  DateRangePreset get preset => _preset;
  DateTime? get anchor => _anchor;

  DateRange get range => DateRanges.resolve(_preset, anchor: _anchor);

  // ─────────────────────────────
  // DATI
  // ─────────────────────────────
  DashboardStats _stats = DashboardStats.empty;
  bool _isLoading = false;
  String? _error;
  bool _loadedOnce = false;

  DashboardStats get stats => _stats;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Aggiorna il preset (e l'eventuale data di riferimento) e ricarica.
  Future<void> setPreset(DateRangePreset preset, {DateTime? anchor}) async {
    _preset = preset;
    _anchor = anchor;
    await load();
  }

  /// Carica le statistiche una sola volta (per il primo accesso alla view).
  Future<void> ensureLoaded() async {
    if (_loadedOnce) return;
    await load();
  }

  Future<void> load() async {
    final api = _api;
    if (api == null) return;

    _isLoading = true;
    _error = null;
    _loadedOnce = true;
    notifyListeners();

    try {
      final r = range;
      _stats = await api.getDashboardStats(
        dateFrom: r.from,
        dateTo: r.to,
      );
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _stats = DashboardStats.empty;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Reset alla disconnessione.
  void reset() {
    _preset = DateRangePreset.meseInCorso;
    _anchor = null;
    _stats = DashboardStats.empty;
    _error = null;
    _loadedOnce = false;
    _isLoading = false;
  }
}
