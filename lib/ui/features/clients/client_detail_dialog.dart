import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend_shared/frontend_shared.dart';

/// Mostra la scheda cliente (read-only) in un dialog.
Future<void> showClientDetail(BuildContext context, String codice) {
  final api = context.read<ApiService>();
  return showDialog(
    context: context,
    builder: (_) => _ClientDetailDialog(api: api, codice: codice),
  );
}

class _ClientDetailDialog extends StatefulWidget {
  final ApiService api;
  final String codice;
  const _ClientDetailDialog({required this.api, required this.codice});

  @override
  State<_ClientDetailDialog> createState() => _ClientDetailDialogState();
}

class _ClientDetailDialogState extends State<_ClientDetailDialog> {
  Client? _client;
  List<Vehicle> _vehicles = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        widget.api.getClient(widget.codice),
        widget.api.getVehicles(widget.codice),
      ]);
      if (!mounted) return;
      setState(() {
        _client = results[0] as Client;
        _vehicles = results[1] as List<Vehicle>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.person, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _client?.ragsoc ?? 'Scheda cliente ${widget.codice}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _error != null
                      ? Padding(
                          padding: const EdgeInsets.all(32),
                          child: SelectableText('Errore: $_error',
                              style: TextStyle(color: Colors.red.shade700)),
                        )
                      : _body(),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Chiudi'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final c = _client!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('Anagrafica'),
          _field('Codice', c.codice),
          _field('Ragione sociale', c.ragsoc),
          _field('P. IVA', c.partitaIva),
          _field('Codice fiscale', c.codFiscale),
          const SizedBox(height: 12),
          _section('Contatti'),
          _field('Email', c.email),
          _field('Telefono', c.telefono),
          _field('Fax', c.fax),
          const SizedBox(height: 12),
          _section('Indirizzo'),
          _field('Indirizzo', c.indirizzo),
          _field('Località', c.localita),
          _field('CAP', c.cap),
          _field('Provincia', c.prov),
          if (c.riferimenti.isNotEmpty) ...[
            const SizedBox(height: 12),
            _section('Riferimenti'),
            Text(c.riferimenti),
          ],
          const SizedBox(height: 12),
          _section('Veicoli (${_vehicles.length})'),
          if (_vehicles.isEmpty)
            const Text('Nessun veicolo')
          else
            ..._vehicles.map((v) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.directions_car_outlined, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(v.label)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary)),
      );

  Widget _field(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 130,
              child: Text(label,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            ),
            Expanded(
              child: SelectableText(value.isEmpty ? '—' : value),
            ),
          ],
        ),
      );
}
