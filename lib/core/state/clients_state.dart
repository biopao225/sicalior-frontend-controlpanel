import 'package:flutter/material.dart';
import 'package:frontend_shared/frontend_shared.dart';

import '../utils/date_ranges.dart';

enum ClientsViewMode { stats, list }

/// Statistiche clickabili → scope dell'elenco.
enum ClientScope { creati, modificati, disabilitatiEmail, disabilitatiAccesso }

extension ClientScopeApi on ClientScope {
  String get value {
    switch (this) {
      case ClientScope.creati:
        return 'creati';
      case ClientScope.modificati:
        return 'modificati';
      case ClientScope.disabilitatiEmail:
        return 'disabilitati_email';
      case ClientScope.disabilitatiAccesso:
        return 'disabilitati_accesso';
    }
  }

  String get label {
    switch (this) {
      case ClientScope.creati:
        return 'Creati';
      case ClientScope.modificati:
        return 'Modificati';
      case ClientScope.disabilitatiEmail:
        return 'Email disabilitata';
      case ClientScope.disabilitatiAccesso:
        return 'Accesso disabilitato';
    }
  }
}

/// Stato della gestione clienti: dashboard statistiche + elenco filtrabile,
/// con le azioni di riga (toggle email / accesso).
class ClientsState extends ChangeNotifier {
  ApiService? _api;
  set api(ApiService value) => _api = value;

  ClientsViewMode view = ClientsViewMode.stats;

  // ─────────────── STATISTICHE ───────────────
  DateRangePreset _preset = DateRangePreset.meseInCorso;
  DateTime? _anchor;
  DateRangePreset get preset => _preset;
  DateTime? get anchor => _anchor;
  DateRange get statsRange => DateRanges.resolve(_preset, anchor: _anchor);

  ClientStats stats = ClientStats.empty;
  bool statsLoading = false;
  String? statsError;
  bool _statsLoaded = false;

  // ─────────────── ELENCO ───────────────
  static const List<String> filterFields = [
    'codice', 'ragsoc', 'cap', 'localita', 'prov',
    'email', 'telefono', 'partitaiva', 'codfiscale',
  ];

  String filterField = 'ragsoc';
  String filterValue = '';

  ClientScope? scope;
  DateTime? _scopeFrom;
  DateTime? _scopeTo;
  String? get scopeLabel => scope?.label;

  int page = 1;
  int perPage = 20;
  int totalPages = 1;
  int totalRows = 0;
  static const List<int> perPageOptions = [20, 50, 100];

  List<ClientListItem> items = [];
  bool listLoading = false;
  String? listError;

  // ─────────────── STATISTICHE ───────────────
  Future<void> ensureLoaded() async {
    if (_statsLoaded) return;
    _statsLoaded = true;
    await loadStats();
  }

  Future<void> setPreset(DateRangePreset preset, {DateTime? anchor}) async {
    _preset = preset;
    _anchor = anchor;
    await loadStats();
  }

  Future<void> loadStats() async {
    final api = _api;
    if (api == null) return;
    statsLoading = true;
    statsError = null;
    notifyListeners();
    try {
      final r = statsRange;
      stats = await api.getClientStats(dateFrom: r.from, dateTo: r.to);
    } catch (e) {
      statsError = e.toString().replaceFirst('Exception: ', '');
      stats = ClientStats.empty;
    } finally {
      statsLoading = false;
      notifyListeners();
    }
  }

  // ─────────────── NAVIGAZIONE STATS → ELENCO ───────────────
  void openListFromStat(ClientScope s) {
    final r = statsRange;
    scope = s;
    _scopeFrom = r.from;
    _scopeTo = r.to;
    filterField = 'ragsoc';
    filterValue = '';
    page = 1;
    view = ClientsViewMode.list;
    notifyListeners();
    loadList();
  }

  void openFullList() {
    scope = null;
    _scopeFrom = null;
    _scopeTo = null;
    filterField = 'ragsoc';
    filterValue = '';
    page = 1;
    view = ClientsViewMode.list;
    notifyListeners();
    loadList();
  }

  void backToStats() {
    view = ClientsViewMode.stats;
    notifyListeners();
  }

  /// Rimuove lo scope (mantiene l'elenco ma su tutti i clienti).
  void clearScope() {
    scope = null;
    _scopeFrom = null;
    _scopeTo = null;
    page = 1;
    loadList();
  }

  // ─────────────── ELENCO ───────────────
  Future<void> loadList() async {
    final api = _api;
    if (api == null) return;
    listLoading = true;
    listError = null;
    notifyListeners();
    try {
      final r = await api.searchClients(
        field: filterField,
        value: filterValue,
        scope: scope?.value,
        dateFrom: _scopeFrom,
        dateTo: _scopeTo,
        page: page,
        perPage: perPage,
      );
      items = r.items;
      totalPages = r.totalPages;
      totalRows = r.totalRows;
    } catch (e) {
      listError = e.toString().replaceFirst('Exception: ', '');
      items = [];
    } finally {
      listLoading = false;
      notifyListeners();
    }
  }

  void setFilterField(String field) {
    if (field == filterField) return;
    filterField = field;
    page = 1;
    loadList();
  }

  void setFilterValue(String value) {
    filterValue = value;
    page = 1;
    loadList();
  }

  void setPage(int p) {
    if (p < 1 || p > totalPages || p == page) return;
    page = p;
    loadList();
  }

  void setPerPage(int v) {
    if (v == perPage) return;
    perPage = v;
    page = 1;
    loadList();
  }

  // ─────────────── AZIONI DI RIGA ───────────────

  /// Toggle invio email. Ritorna un messaggio d'errore o null se ok.
  Future<String?> toggleEmail(ClientListItem item) async {
    final api = _api;
    if (api == null) return 'Servizio non disponibile';
    final enable = item.emailDisabled; // se disabilitata → abilita
    try {
      await api.toggleClientEmail(item.codice, enable);
      _replace(item.copyWith(emailDisabled: !enable));
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  /// Toggle accesso area clienti. Ritorna un messaggio d'errore o null se ok.
  Future<String?> toggleAccess(ClientListItem item) async {
    final api = _api;
    if (api == null) return 'Servizio non disponibile';
    if (item.accessStatus == ClientAccessStatus.none) {
      return 'Nessun utente registrato per questo cliente';
    }
    final enable = item.accessStatus == ClientAccessStatus.disabled;
    try {
      await api.toggleClientAccess(item.codice, enable);
      _replace(item.copyWith(
        accessStatus:
            enable ? ClientAccessStatus.active : ClientAccessStatus.disabled,
      ));
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  void _replace(ClientListItem updated) {
    final i = items.indexWhere((e) => e.codice == updated.codice);
    if (i != -1) {
      items[i] = updated;
      notifyListeners();
    }
  }

  void reset() {
    view = ClientsViewMode.stats;
    _preset = DateRangePreset.meseInCorso;
    _anchor = null;
    stats = ClientStats.empty;
    statsError = null;
    _statsLoaded = false;
    statsLoading = false;
    scope = null;
    _scopeFrom = null;
    _scopeTo = null;
    filterField = 'ragsoc';
    filterValue = '';
    page = 1;
    perPage = 20;
    totalPages = 1;
    totalRows = 0;
    items = [];
    listError = null;
    listLoading = false;
  }
}
