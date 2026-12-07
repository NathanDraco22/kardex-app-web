import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Formateador de código CAI en grupos 6-6-6-6-6-2 (máximo 32 caracteres alfanuméricos).
class HondurasCaiInputFormatter extends TextInputFormatter {
  static const List<int> _groupSizes = [6, 6, 6, 6, 6, 2];
  static const int _maxRawLength = 32;
  static final RegExp _nonAlnum = RegExp(r'[^A-Z0-9]');

  /// Normaliza y formatea [rawText] al patrón `XXXXXX-XXXXXX-XXXXXX-XXXXXX-XXXXXX-XX`.
  static String format(String rawText) {
    final cleaned = rawText.toUpperCase().replaceAll(_nonAlnum, '');
    final limited = cleaned.length > _maxRawLength
        ? cleaned.substring(0, _maxRawLength)
        : cleaned;

    final buffer = StringBuffer();
    var offset = 0;
    for (var i = 0; i < _groupSizes.length && offset < limited.length; i++) {
      if (i > 0) buffer.write('-');
      final end = (offset + _groupSizes[i]).clamp(0, limited.length);
      buffer.write(limited.substring(offset, end));
      offset = end;
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = format(newValue.text);
    final selEnd = newValue.selection.end;
    if (selEnd < 0) {
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }

    final prefixRaw = newValue.text
        .substring(0, selEnd.clamp(0, newValue.text.length))
        .toUpperCase()
        .replaceAll(_nonAlnum, '');
    final targetAlnumCount = prefixRaw.length.clamp(0, _maxRawLength);

    var alnumSeen = 0;
    var cursorOffset = 0;
    while (cursorOffset < formatted.length && alnumSeen < targetAlnumCount) {
      if (formatted[cursorOffset] != '-') {
        alnumSeen++;
      }
      cursorOffset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}

class _CaiAlertBadge {
  const _CaiAlertBadge({
    required this.label,
    required this.isCritical,
  });

  final String label;
  final bool isCritical;
}

List<_CaiAlertBadge> _evaluateCaiAlerts(
  FiscalAuthorizationInDb auth,
  HondurasEmisorProps emisor,
) {
  if (auth.status != FiscalAuthorizationStatus.active) {
    return const [];
  }

  final alerts = <_CaiAlertBadge>[];
  final remaining = auth.remainingCount;
  if (remaining <= emisor.lowRangeAlertThreshold) {
    alerts.add(
      _CaiAlertBadge(
        label: 'Rango bajo: quedan $remaining',
        isCritical: remaining == 0,
      ),
    );
  }

  final parsedDeadline = DateTime.tryParse(auth.emissionDeadline);
  if (parsedDeadline != null) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(
      parsedDeadline.year,
      parsedDeadline.month,
      parsedDeadline.day,
    );
    final daysRemaining = deadline.difference(today).inDays;
    if (daysRemaining < 0) {
      alerts.add(const _CaiAlertBadge(label: 'Vencido', isCritical: true));
    } else if (daysRemaining <= emisor.expiringDaysAlertThreshold) {
      final label = daysRemaining == 0
          ? 'Vence hoy'
          : 'Vence en $daysRemaining días';
      alerts.add(_CaiAlertBadge(label: label, isCritical: false));
    }
  }

  return alerts;
}

/// Muestra el diálogo de gestión de autorizaciones CAI (Honduras SAR) por sucursal.
Future<void> showHondurasCaiAuthorizationsDialog(BuildContext context) {
  final branchesRepository = context.read<BranchesRepository>();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _HondurasCaiAuthorizationsDialog(
      fiscalRepository: getIt<FiscalAuthorizationsRepository>(),
      branchesRepository: branchesRepository,
    ),
  );
}

class _HondurasCaiAuthorizationsDialog extends StatefulWidget {
  const _HondurasCaiAuthorizationsDialog({
    required this.fiscalRepository,
    required this.branchesRepository,
  });

  final FiscalAuthorizationsRepository fiscalRepository;
  final BranchesRepository branchesRepository;

  @override
  State<_HondurasCaiAuthorizationsDialog> createState() =>
      _HondurasCaiAuthorizationsDialogState();
}

class _HondurasCaiAuthorizationsDialogState
    extends State<_HondurasCaiAuthorizationsDialog> {
  static const String _allBranchesKey = '__all__';

  List<BranchInDb> _branches = const [];
  List<FiscalAuthorizationInDb> _authorizations = const [];
  String _selectedBranchId = _allBranchesKey;
  bool _isLoading = true;
  bool _isActionRunning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final branches = widget.branchesRepository.branches.isNotEmpty
          ? widget.branchesRepository.branches
          : await widget.branchesRepository.getAllBranches();
      final auths = await widget.fiscalRepository.getAllAuthorizations(
        branchId: _selectedBranchId == _allBranchesKey
            ? null
            : _selectedBranchId,
      );
      if (!mounted) return;
      setState(() {
        _branches = branches;
        _authorizations = auths;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshAuthorizations() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final auths = await widget.fiscalRepository.getAllAuthorizations(
        branchId: _selectedBranchId == _allBranchesKey
            ? null
            : _selectedBranchId,
      );
      if (!mounted) return;
      setState(() {
        _authorizations = auths;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _branchName(String branchId) {
    for (final b in _branches) {
      if (b.id == branchId) return b.name;
    }
    return branchId;
  }

  String _documentTypeLabel(String code) {
    switch (code) {
      case '01':
        return '01 · Factura';
      case '06':
        return '06 · Nota de Crédito';
      default:
        return code;
    }
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() {
      _isActionRunning = true;
      _error = null;
    });
    try {
      await action();
      await _refreshAuthorizations();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isActionRunning = false);
      }
    }
  }

  Future<void> _openCreateDialog() async {
    if (_branches.isEmpty) {
      setState(() => _error = 'No hay sucursales disponibles para asignar un CAI.');
      return;
    }
    final initialBranchId = _selectedBranchId == _allBranchesKey
        ? _branches.first.id
        : _selectedBranchId;

    final body = await showDialog<CreateFiscalAuthorization>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _CreateCaiRangeDialog(
        branches: _branches,
        initialBranchId: initialBranchId,
      ),
    );
    if (body == null || !mounted) return;

    await _runAction(() => widget.fiscalRepository.createAuthorization(body));
  }

  Future<void> _activate(FiscalAuthorizationInDb auth) async {
    await _runAction(
      () => widget.fiscalRepository.activateAuthorization(auth.id),
    );
  }

  Future<void> _reconcile(FiscalAuthorizationInDb auth) async {
    final request = await showDialog<ReconcileSequenceRequest>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ReconcileSequenceDialog(authorization: auth),
    );
    if (request == null || !mounted) return;

    await _runAction(
      () => widget.fiscalRepository.reconcileSequence(auth.id, request),
    );
  }

  Future<void> _showUnusedReport(FiscalAuthorizationInDb auth) async {
    setState(() {
      _isActionRunning = true;
      _error = null;
    });
    try {
      final report = await widget.fiscalRepository.getUnusedReport(auth.id);
      if (!mounted) return;
      setState(() => _isActionRunning = false);
      await showDialog<void>(
        context: context,
        builder: (context) => _UnusedReportDialog(report: report),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isActionRunning = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _delete(FiscalAuthorizationInDb auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar rango CAI'),
        content: Text(
          '¿Deseas eliminar el rango CAI ${auth.cai} '
          '(${auth.rangeStart} - ${auth.rangeEnd})? Solo se pueden eliminar rangos sin folios emitidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _runAction(
      () => widget.fiscalRepository.deleteAuthorization(auth.id),
    );
  }

  HondurasEmisorProps _readEmisorProps(BuildContext context) {
    try {
      final props = context
          .read<AppSettingsCubit>()
          .policy
          .fiscalPolicy
          .settings
          .props;
      if (props.isEmpty) return const HondurasEmisorProps();
      return HondurasEmisorProps.fromMap(props);
    } catch (_) {
      return const HondurasEmisorProps();
    }
  }

  @override
  Widget build(BuildContext context) {
    final emisorProps = _readEmisorProps(context);
    final activeAlertsCount = _authorizations
        .where((auth) => _evaluateCaiAlerts(auth, emisorProps).isNotEmpty)
        .length;
    final hasCriticalAlert = _authorizations.any(
      (auth) => _evaluateCaiAlerts(auth, emisorProps).any((a) => a.isCritical),
    );

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.teal.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.confirmation_number_outlined,
              color: Colors.teal.shade700,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rangos CAI (Honduras SAR)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Administra autorizaciones, activación y conciliación por sucursal',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.normal,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: (_isLoading || _isActionRunning)
                ? null
                : _openCreateDialog,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.teal.shade700,
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Nuevo Rango CAI'),
          ),
        ],
      ),
      content: SizedBox(
        width: 760,
        height: 500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedBranchId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Sucursal',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: _allBranchesKey,
                        child: Text('Todas las sucursales'),
                      ),
                      ..._branches.map(
                        (branch) => DropdownMenuItem<String>(
                          value: branch.id,
                          child: Text(
                            branch.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (_isLoading || _isActionRunning)
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() => _selectedBranchId = value);
                            _refreshAuthorizations();
                          },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Actualizar',
                  onPressed: (_isLoading || _isActionRunning)
                      ? null
                      : _refreshAuthorizations,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: Colors.red.shade900,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (!_isLoading && activeAlertsCount > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: hasCriticalAlert
                      ? Colors.red.shade50
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: hasCriticalAlert
                        ? Colors.red.shade300
                        : Colors.orange.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 20,
                      color: hasCriticalAlert
                          ? Colors.red.shade800
                          : Colors.orange.shade900,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        activeAlertsCount == 1
                            ? 'Hay 1 autorización CAI activa con alerta de rango bajo o vencimiento.'
                            : 'Hay $activeAlertsCount autorizaciones CAI activas con alerta de rango bajo o vencimiento.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: hasCriticalAlert
                              ? Colors.red.shade900
                              : Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _authorizations.isEmpty
                  ? const Center(
                      child: Text(
                        'No hay rangos CAI registrados para esta selección.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _authorizations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final auth = _authorizations[index];
                        return _CaiAuthorizationCard(
                          auth: auth,
                          alerts: _evaluateCaiAlerts(auth, emisorProps),
                          branchName: _branchName(auth.branchId),
                          documentTypeLabel: _documentTypeLabel(
                            auth.documentType,
                          ),
                          disabled: _isActionRunning,
                          onActivate: () => _activate(auth),
                          onReconcile: () => _reconcile(auth),
                          onUnusedReport: () => _showUnusedReport(auth),
                          onDelete: () => _delete(auth),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isActionRunning
              ? null
              : () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

class _CaiAuthorizationCard extends StatelessWidget {
  const _CaiAuthorizationCard({
    required this.auth,
    required this.alerts,
    required this.branchName,
    required this.documentTypeLabel,
    required this.disabled,
    required this.onActivate,
    required this.onReconcile,
    required this.onUnusedReport,
    required this.onDelete,
  });

  final FiscalAuthorizationInDb auth;
  final List<_CaiAlertBadge> alerts;
  final String branchName;
  final String documentTypeLabel;
  final bool disabled;
  final VoidCallback onActivate;
  final VoidCallback onReconcile;
  final VoidCallback onUnusedReport;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = switch (auth.status) {
      FiscalAuthorizationStatus.active => ('Activo', Colors.green.shade700),
      FiscalAuthorizationStatus.next => ('Siguiente', Colors.blue.shade700),
      FiscalAuthorizationStatus.exhausted => ('Agotado', Colors.grey.shade700),
      FiscalAuthorizationStatus.expired => ('Vencido', Colors.red.shade700),
      FiscalAuthorizationStatus.suspended => (
        'Suspendido',
        Colors.orange.shade800,
      ),
    };

    final remaining = auth.remainingCount;
    final canActivate =
        auth.status == FiscalAuthorizationStatus.next ||
        auth.status == FiscalAuthorizationStatus.suspended;
    final canDelete =
        auth.currentSequence == 0 &&
        auth.status != FiscalAuthorizationStatus.active;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: auth.status == FiscalAuthorizationStatus.active
              ? Colors.green.shade300
              : Colors.grey.shade300,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    documentTypeLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal.shade900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    branchName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  'Vence: ${auth.emissionDeadline}',
                  style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (alerts.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: alerts.map((alert) {
                  final bg = alert.isCritical
                      ? Colors.red.shade50
                      : Colors.orange.shade50;
                  final border = alert.isCritical
                      ? Colors.red.shade300
                      : Colors.orange.shade300;
                  final fg = alert.isCritical
                      ? Colors.red.shade800
                      : Colors.orange.shade900;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: fg,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          alert.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
            SelectableText(
              'CAI: ${auth.cai}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Prefijo: ${auth.establishmentCode}-${auth.emissionPointCode}-${auth.documentType}   ·   '
              'Rango: ${auth.rangeStart} - ${auth.rangeEnd}   ·   '
              'Último emitido: ${auth.currentSequence == 0 ? 'Ninguno' : auth.currentSequence}   ·   '
              'Disponibles: $remaining',
              style: const TextStyle(fontSize: 12.5, color: Colors.black87),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (canActivate)
                  OutlinedButton.icon(
                    onPressed: disabled ? null : onActivate,
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Activar'),
                  ),
                OutlinedButton.icon(
                  onPressed: disabled ? null : onReconcile,
                  icon: const Icon(Icons.sync_rounded, size: 16),
                  label: const Text('Conciliar secuencia'),
                ),
                OutlinedButton.icon(
                  onPressed: disabled ? null : onUnusedReport,
                  icon: const Icon(Icons.assignment_outlined, size: 16),
                  label: const Text('No utilizados'),
                ),
                if (canDelete)
                  OutlinedButton.icon(
                    onPressed: disabled ? null : onDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Eliminar'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateCaiRangeDialog extends StatefulWidget {
  const _CreateCaiRangeDialog({
    required this.branches,
    required this.initialBranchId,
  });

  final List<BranchInDb> branches;
  final String initialBranchId;

  @override
  State<_CreateCaiRangeDialog> createState() => _CreateCaiRangeDialogState();
}

class _CreateCaiRangeDialogState extends State<_CreateCaiRangeDialog> {
  late String _branchId;
  String _documentType = '01';
  bool _activateImmediately = true;
  bool _autoFormatCai = true;
  late DateTime _deadline;

  late final TextEditingController _caiController;
  late final TextEditingController _establishmentController;
  late final TextEditingController _emissionPointController;
  late final TextEditingController _rangeStartController;
  late final TextEditingController _rangeEndController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _branchId = widget.initialBranchId;
    _deadline = DateTime.now().add(const Duration(days: 365));
    _caiController = TextEditingController();
    _establishmentController = TextEditingController(text: '001');
    _emissionPointController = TextEditingController(text: '001');
    _rangeStartController = TextEditingController(text: '1');
    _rangeEndController = TextEditingController(text: '1000');
  }

  @override
  void dispose() {
    _caiController.dispose();
    _establishmentController.dispose();
    _emissionPointController.dispose();
    _rangeStartController.dispose();
    _rangeEndController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _deadline = picked);
    }
  }

  void _submit() {
    final cai = _caiController.text.trim().toUpperCase();
    final est = _establishmentController.text.trim().padLeft(3, '0');
    final pto = _emissionPointController.text.trim().padLeft(3, '0');
    final start = int.tryParse(_rangeStartController.text.trim());
    final end = int.tryParse(_rangeEndController.text.trim());

    if (cai.isEmpty) {
      setState(() => _error = 'Ingresa el código CAI autorizado por el SAR.');
      return;
    }
    if (!RegExp(r'^\d{3}$').hasMatch(est) || !RegExp(r'^\d{3}$').hasMatch(pto)) {
      setState(() {
        _error = 'Establecimiento y punto de emisión deben tener 3 dígitos.';
      });
      return;
    }
    if (start == null || start < 1 || end == null || end < start) {
      setState(() {
        _error = 'Verifica que el rango inicial y final sean válidos.';
      });
      return;
    }

    Navigator.of(context).pop(
      CreateFiscalAuthorization(
        branchId: _branchId,
        documentType: _documentType,
        cai: cai,
        establishmentCode: est,
        emissionPointCode: pto,
        rangeStart: start,
        rangeEnd: end,
        emissionDeadline: DateFormat('yyyy-MM-dd').format(_deadline),
        activateImmediately: _activateImmediately,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Nuevo Rango CAI'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _branchId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Sucursal',
                  border: OutlineInputBorder(),
                ),
                items: widget.branches
                    .map(
                      (b) => DropdownMenuItem<String>(
                        value: b.id,
                        child: Text(b.name, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _branchId = val);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _documentType,
                decoration: const InputDecoration(
                  labelText: 'Tipo de Documento SAR',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: '01', child: Text('01 · Factura')),
                  DropdownMenuItem(
                    value: '06',
                    child: Text('06 · Nota de Crédito'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _documentType = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _caiController,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: _autoFormatCai
                    ? [HondurasCaiInputFormatter()]
                    : null,
                decoration: InputDecoration(
                  labelText: 'Código CAI *',
                  hintText: _autoFormatCai
                      ? 'A1B2C3-D4E5F6-010203-040506-070809-AB'
                      : 'Ingresa el código CAI',
                  border: const OutlineInputBorder(),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Autoformatear CAI (6-6-6-6-6-2)',
                  style: TextStyle(fontSize: 13),
                ),
                value: _autoFormatCai,
                onChanged: (val) {
                  final enabled = val ?? false;
                  setState(() {
                    _autoFormatCai = enabled;
                    if (enabled && _caiController.text.isNotEmpty) {
                      final formatted = HondurasCaiInputFormatter.format(
                        _caiController.text,
                      );
                      _caiController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(
                          offset: formatted.length,
                        ),
                      );
                    }
                  });
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _establishmentController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Establecimiento (3)',
                        hintText: '001',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _emissionPointController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Punto Emisión (3)',
                        hintText: '001',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _rangeStartController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Rango Inicial',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _rangeEndController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Rango Final',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDeadline,
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Fecha Límite de Emisión',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                  ),
                  child: Text(DateFormat('yyyy-MM-dd').format(_deadline)),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activar inmediatamente'),
                value: _activateImmediately,
                onChanged: (val) => setState(() => _activateImmediately = val),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: Colors.teal.shade700),
          child: const Text('Crear Rango'),
        ),
      ],
    );
  }
}

class _ReconcileSequenceDialog extends StatefulWidget {
  const _ReconcileSequenceDialog({required this.authorization});

  final FiscalAuthorizationInDb authorization;

  @override
  State<_ReconcileSequenceDialog> createState() =>
      _ReconcileSequenceDialogState();
}

class _ReconcileSequenceDialogState extends State<_ReconcileSequenceDialog> {
  late final TextEditingController _sequenceController;
  late final TextEditingController _reasonController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sequenceController = TextEditingController(
      text: widget.authorization.currentSequence.toString(),
    );
    _reasonController = TextEditingController();
  }

  @override
  void dispose() {
    _sequenceController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final seq = int.tryParse(_sequenceController.text.trim());
    final reason = _reasonController.text.trim();
    if (seq == null ||
        seq < 0 ||
        seq > widget.authorization.rangeEnd ||
        (seq > 0 && seq < widget.authorization.rangeStart)) {
      setState(() {
        _error =
            'El correlativo debe ser 0 o estar entre '
            '${widget.authorization.rangeStart} y ${widget.authorization.rangeEnd}.';
      });
      return;
    }
    if (reason.isEmpty) {
      setState(() => _error = 'Ingresa el motivo de la conciliación.');
      return;
    }
    Navigator.of(context).pop(
      ReconcileSequenceRequest(lastUsedSequence: seq, reason: reason),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Conciliar Secuencia'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'CAI: ${widget.authorization.cai}\n'
              'Rango autorizado: ${widget.authorization.rangeStart} - ${widget.authorization.rangeEnd}',
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sequenceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Último correlativo utilizado',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Motivo de conciliación *',
                hintText: 'Ej. Ajuste por folios emitidos en contingencia',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: Colors.teal.shade700),
          child: const Text('Conciliar'),
        ),
      ],
    );
  }
}

class _UnusedReportDialog extends StatelessWidget {
  const _UnusedReportDialog({required this.report});

  final UnusedRangeReport report;

  @override
  Widget build(BuildContext context) {
    final hint = report.sarNoticeDeadlineHint.trim().isNotEmpty
        ? report.sarNoticeDeadlineHint.trim()
        : 'Recuerda notificar los documentos fiscales no utilizados al SAR '
            'dentro de los primeros 10 días hábiles del mes siguiente al vencimiento o cierre.';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Reporte de Folios No Utilizados'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              'CAI: ${report.cai}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Tipo de documento: ${report.documentType}'),
            Text('Cantidad no utilizada: ${report.unusedCount}'),
            const SizedBox(height: 6),
            Text(
              'Desde: ${report.unusedStartFormatted ?? report.unusedStart}',
            ),
            Text(
              'Hasta: ${report.unusedEndFormatted ?? report.unusedEnd}',
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Colors.amber.shade900,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hint,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          style: FilledButton.styleFrom(backgroundColor: Colors.teal.shade700),
          child: const Text('Entendido'),
        ),
      ],
    );
  }
}
