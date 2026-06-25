import 'package:flutter/material.dart';
import 'package:frontend_shared/frontend_shared.dart';

/// Stato della gestione notifiche: filtri, paginazione, elenco e azioni
/// (viewed / forwarded).
class NotificationsState extends ChangeNotifier {
  ApiService? _api;
  set api(ApiService value) => _api = value;

  /// Sorgenti note (allineate alle costanti backend NotificationSource).
  static const List<String> sources = [
    'DOCUMENTI',
    'RICHIAMI',
    'VEICOLI',
    'CLIENTI',
    'DIPENDENTI',
    'SYSTEM',
  ];

  // ─────────────── FILTRI ───────────────
  String? severity; // ERROR | WARNING | INFO
  String? source;
  int? typeId;
  DateTime? dateFrom;
  DateTime? dateTo;
  bool forwardedOnly = false;

  // ─────────────── TIPI (per filtro) ───────────────
  List<NotificationTypeOption> types = [];

  // ─────────────── PAGINAZIONE ───────────────
  int page = 1;
  int perPage = 20;
  int totalPages = 1;
  int totalRows = 0;
  static const List<int> perPageOptions = [20, 50, 100];

  // ─────────────── DATI ───────────────
  List<NotificationItem> items = [];
  bool isLoading = false;
  String? error;
  bool _loadedOnce = false;

  // ─────────────── SELEZIONE (stile Gmail) ───────────────
  final Set<String> _selected = {};

  /// Quando true, l'operazione riguarda TUTTE le notifiche che corrispondono
  /// ai filtri (bypassa la paginazione), non solo gli id selezionati.
  bool _selectAllMatching = false;

  bool get selectAllMatching => _selectAllMatching;

  bool isSelected(String id) => _selectAllMatching || _selected.contains(id);

  bool get hasSelection => _selectAllMatching || _selected.isNotEmpty;

  /// Numero di elementi coinvolti dall'operazione.
  int get selectionCount =>
      _selectAllMatching ? totalRows : _selected.length;

  /// Tutti gli elementi della pagina corrente sono selezionati.
  bool get allOnPageSelected =>
      items.isNotEmpty && items.every((i) => _selected.contains(i.id));

  /// Mostra il banner "seleziona tutte le N" (più pagine disponibili).
  bool get canSelectAllMatching =>
      !_selectAllMatching && allOnPageSelected && totalRows > items.length;

  List<String> get _pageIds => items.map((e) => e.id).toList();

  void toggleSelect(String id) {
    if (_selectAllMatching) {
      // Esce dalla modalità "tutti": riparte dalla pagina meno l'elemento.
      _selectAllMatching = false;
      _selected
        ..clear()
        ..addAll(_pageIds)
        ..remove(id);
    } else {
      if (!_selected.add(id)) _selected.remove(id);
    }
    notifyListeners();
  }

  void selectAllOnPage() {
    _selectAllMatching = false;
    _selected
      ..clear()
      ..addAll(_pageIds);
    notifyListeners();
  }

  void selectNone() {
    _selectAllMatching = false;
    _selected.clear();
    notifyListeners();
  }

  void invertOnPage() {
    _selectAllMatching = false;
    final current = Set<String>.from(_selected);
    _selected
      ..clear()
      ..addAll(_pageIds.where((id) => !current.contains(id)));
    notifyListeners();
  }

  /// Estende la selezione a tutte le notifiche che corrispondono ai filtri.
  void selectAllMatchingFilter() {
    _selectAllMatching = true;
    notifyListeners();
  }

  void _clearSelection() {
    _selected.clear();
    _selectAllMatching = false;
  }

  /// Applica viewed (true/false) alla selezione corrente.
  Future<void> setSelectedViewed(bool viewed) async {
    final api = _api;
    if (api == null || !hasSelection) return;

    isLoading = true;
    notifyListeners();

    try {
      if (_selectAllMatching) {
        await api.setNotificationsViewedByFilter(
          viewed: viewed,
          severity: severity,
          source: source,
          type: typeId,
          dateFrom: dateFrom,
          dateTo: dateTo,
          forwarded: forwardedOnly ? true : null,
        );
      } else {
        await api.setNotificationsViewedByIds(_selected.toList(), viewed);
      }
      _clearSelection();
      await load(); // ricarica (load azzera comunque la selezione)
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> ensureLoaded() async {
    if (_loadedOnce) return;
    _loadedOnce = true;
    await Future.wait([_loadTypes(), load()]);
  }

  Future<void> _loadTypes() async {
    final api = _api;
    if (api == null) return;
    try {
      types = await api.getNotificationTypes();
      notifyListeners();
    } catch (_) {
      // il filtro tipo resterà vuoto, non bloccante
    }
  }

  Future<void> load() async {
    final api = _api;
    if (api == null) return;

    isLoading = true;
    error = null;
    _clearSelection();
    notifyListeners();

    try {
      final result = await api.searchNotifications(
        severity: severity,
        source: source,
        type: typeId,
        dateFrom: dateFrom,
        dateTo: dateTo,
        forwarded: forwardedOnly ? true : null,
        page: page,
        perPage: perPage,
      );
      items = result.items;
      totalPages = result.totalPages;
      totalRows = result.totalRows;
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      items = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ─────────────── FILTRI (setter → reset pagina + reload) ───────────────
  void setSeverity(String? v) => _applyFilter(() => severity = v);
  void setSource(String? v) => _applyFilter(() => source = v);
  void setType(int? v) => _applyFilter(() => typeId = v);
  void setDateFrom(DateTime? v) => _applyFilter(() => dateFrom = v);
  void setDateTo(DateTime? v) => _applyFilter(() => dateTo = v);
  void setForwardedOnly(bool v) => _applyFilter(() => forwardedOnly = v);

  void clearFilters() {
    severity = null;
    source = null;
    typeId = null;
    dateFrom = null;
    dateTo = null;
    forwardedOnly = false;
    page = 1;
    load();
  }

  void _applyFilter(VoidCallback mutate) {
    mutate();
    page = 1;
    load();
  }

  // ─────────────── PAGINAZIONE ───────────────
  void setPage(int p) {
    if (p < 1 || p > totalPages || p == page) return;
    page = p;
    load();
  }

  void setPerPage(int v) {
    if (v == perPage) return;
    perPage = v;
    page = 1;
    load();
  }

  // ─────────────── AZIONI ───────────────

  /// Segna come visualizzata (prima visualizzazione): aggiornamento ottimistico.
  Future<void> markViewed(NotificationItem item) async {
    if (item.viewed) return;
    final api = _api;
    if (api == null) return;

    _replace(item.copyWith(viewed: true));
    try {
      await api.markNotificationViewed(item.id);
    } catch (_) {
      _replace(item.copyWith(viewed: false)); // rollback
    }
  }

  /// Imposta/rimuove la posposizione; ricarica per aggiornare l'ordinamento.
  Future<void> toggleForwarded(NotificationItem item) async {
    final api = _api;
    if (api == null) return;

    final target = !item.forwarded;
    _replace(item.copyWith(forwarded: target));
    try {
      await api.setNotificationForwarded(item.id, target);
      await load(); // riordina (pinned in cima)
    } catch (_) {
      _replace(item.copyWith(forwarded: !target)); // rollback
    }
  }

  void _replace(NotificationItem updated) {
    final i = items.indexWhere((e) => e.id == updated.id);
    if (i != -1) {
      items[i] = updated;
      notifyListeners();
    }
  }

  void reset() {
    severity = null;
    source = null;
    typeId = null;
    dateFrom = null;
    dateTo = null;
    forwardedOnly = false;
    page = 1;
    perPage = 20;
    totalPages = 1;
    totalRows = 0;
    items = [];
    types = [];
    error = null;
    isLoading = false;
    _loadedOnce = false;
    _clearSelection();
  }
}
