import 'package:flutter/material.dart';
import 'package:frontend_shared/frontend_shared.dart';

/// Stato della gestione dipendenti: elenco e modifica nome.
class EmployeesState extends ChangeNotifier {
  ApiService? _api;
  set api(ApiService value) => _api = value;

  List<Employee> items = [];
  bool isLoading = false;
  String? error;
  bool _loadedOnce = false;

  Future<void> ensureLoaded() async {
    if (_loadedOnce) return;
    _loadedOnce = true;
    await load();
  }

  Future<void> load() async {
    final api = _api;
    if (api == null) return;

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      items = await api.getEmployees();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      items = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Aggiorna il nome (ottimistico, con rollback in caso di errore).
  Future<void> updateName(Employee employee, String nome) async {
    final api = _api;
    if (api == null) return;

    final trimmed = nome.trim();
    if (trimmed.isEmpty || trimmed == employee.nome) return;

    final i = items.indexWhere((e) => e.id == employee.id);
    if (i == -1) return;

    final previous = items[i];
    items[i] = previous.copyWith(nome: trimmed);
    notifyListeners();

    try {
      await api.updateEmployeeName(employee.id, trimmed);
    } catch (e) {
      items[i] = previous; // rollback
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  void reset() {
    items = [];
    error = null;
    isLoading = false;
    _loadedOnce = false;
  }
}
