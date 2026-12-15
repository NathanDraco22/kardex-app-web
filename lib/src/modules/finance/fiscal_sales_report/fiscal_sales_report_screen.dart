import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/cubits/fiscal_sales_report/fiscal_sales_report_cubit.dart';
import 'package:kardex_app_front/src/cubits/fiscal_sales_report/fiscal_sales_report_state.dart';
import 'package:kardex_app_front/src/tools/exports/excel/fiscal_sales_report_excel_exporter.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/reports/fiscal_sales_report_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf_export_tool.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trina_grid/trina_grid.dart';

class FiscalSalesReportScreen extends StatelessWidget {
  const FiscalSalesReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reportsRepo = context.read<ReportsRepository>();
    return BlocProvider(
      create: (_) => FiscalSalesReportCubit(reportsRepo),
      child: const _FiscalSalesReportView(),
    );
  }
}

class _FiscalSalesReportView extends StatefulWidget {
  const _FiscalSalesReportView();

  @override
  State<_FiscalSalesReportView> createState() => _FiscalSalesReportViewState();
}

class _FiscalSalesReportViewState extends State<_FiscalSalesReportView> {
  late DateTime _startDate;
  late DateTime _endDate;
  String? _selectedBranchId;
  String? _selectedDocumentType;
  bool _includeInvalidated = true;
  bool _exporting = false;
  List<BranchInDb> _branches = const [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month, now.day);
    if (getIt.isRegistered<AuthCubit>()) {
      final currentBranch = getIt<AuthCubit>().currentBranchId;
      if (currentBranch.isNotEmpty) {
        _selectedBranchId = currentBranch;
      }
    }
    _loadBranches();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchReport());
  }

  Future<void> _loadBranches() async {
    try {
      final repo = context.read<BranchesRepository>();
      final branches = await repo.getAllBranches();
      if (!mounted) return;
      setState(() {
        _branches = branches;
      });
    } catch (_) {
      // Si no hay acceso a listar sucursales, se conserva la sucursal actual.
    }
  }

  void _fetchReport() {
    context.read<FiscalSalesReportCubit>().loadReport(
      startDate: _startDate,
      endDate: _endDate,
      branchId: _selectedBranchId,
      documentType: _selectedDocumentType,
      includeInvalidated: _includeInvalidated,
    );
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      helpText: 'Seleccionar período del Libro de Ventas',
    );
    if (picked == null) return;
    setState(() {
      _startDate = picked.start;
      _endDate = picked.end;
    });
    _fetchReport();
  }

  BranchInDb? _resolveActiveBranch() {
    if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty) {
      for (final b in _branches) {
        if (b.id == _selectedBranchId) return b;
      }
    }
    if (_branches.isNotEmpty) return _branches.first;
    return null;
  }

  String _resolveIssuerName() {
    final branch = _resolveActiveBranch();
    if (branch != null && branch.name.isNotEmpty) {
      return branch.name;
    }
    return 'Emisor';
  }

  String? _resolveIssuerTaxId() {
    final branch = _resolveActiveBranch();
    if (branch != null && branch.idCard.trim().isNotEmpty) {
      return branch.idCard.trim();
    }
    return null;
  }

  String? _resolveBranchName() {
    if (_selectedBranchId == null || _selectedBranchId!.isEmpty) {
      return 'Todas las sucursales';
    }
    for (final b in _branches) {
      if (b.id == _selectedBranchId) return b.name;
    }
    return _selectedBranchId;
  }

  Future<void> _exportExcel(FiscalSalesReport report) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      await FiscalSalesReportExcelExporter.exportAndSave(
        report: report,
        issuerName: _resolveIssuerName(),
        issuerTaxId: _resolveIssuerTaxId(),
        branchName: _resolveBranchName(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Libro de Ventas exportado a Excel (.xlsx).'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al exportar Excel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportPdf(FiscalSalesReport report) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final template = FiscalSalesReportPdfTemplate(
        report: report,
        issuerName: _resolveIssuerName(),
        issuerTaxId: _resolveIssuerTaxId(),
        branchName: _resolveBranchName(),
      );
      final startStr = DateTimeTool.formatyyyyMMdd(report.startDate);
      final endStr = DateTimeTool.formatyyyyMMdd(report.endDate);
      await PdfExportTool.export(
        template,
        fileName: 'libro_ventas_sar_${startStr}_$endStr.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al exportar PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Libro de Ventas Fiscal (SAR)'),
        actions: [
          BlocBuilder<FiscalSalesReportCubit, FiscalSalesReportState>(
            builder: (context, state) {
              final report = state is FiscalSalesReportSuccess
                  ? state.report
                  : null;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: report == null || _exporting
                        ? null
                        : () => _exportExcel(report),
                    icon: const Icon(Icons.table_view_outlined, size: 18),
                    label: const Text('Exportar Excel (.xlsx)'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: report == null || _exporting
                        ? null
                        : () => _exportPdf(report),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Exportar PDF'),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Actualizar',
                    onPressed: _fetchReport,
                    icon: const Icon(Icons.refresh),
                  ),
                  const SizedBox(width: 8),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFiltersBar(context),
          const Divider(height: 1),
          Expanded(
            child: BlocBuilder<FiscalSalesReportCubit, FiscalSalesReportState>(
              builder: (context, state) {
                if (state is FiscalSalesReportLoading ||
                    state is FiscalSalesReportInitial) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is FiscalSalesReportFailure) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 40,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 8),
                        Text(state.message),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _fetchReport,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                final report = (state as FiscalSalesReportSuccess).report;
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildKpiRow(context, report.summary),
                      const SizedBox(height: 12),
                      Expanded(
                        child: report.rows.isEmpty
                            ? const Center(
                                child: Text(
                                  'No se encontraron documentos fiscales en el período seleccionado.',
                                ),
                              )
                            : _FiscalSalesTrinaGrid(report: report),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersBar(BuildContext context) {
    final rangeLabel =
        '${DateTimeTool.formatddMMyy(_startDate)} — ${DateTimeTool.formatddMMyy(_endDate)}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: _pickDateRange,
            icon: const Icon(Icons.date_range_outlined, size: 18),
            label: Text(rangeLabel),
          ),
          if (_branches.isNotEmpty)
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String?>(
                initialValue: _branches.any((b) => b.id == _selectedBranchId)
                    ? _selectedBranchId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Sucursal',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todas las sucursales'),
                  ),
                  ..._branches.map(
                    (b) => DropdownMenuItem<String?>(
                      value: b.id,
                      child: Text(b.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _selectedBranchId = value);
                  _fetchReport();
                },
              ),
            ),
          SizedBox(
            width: 200,
            child: DropdownButtonFormField<String?>(
              initialValue: _selectedDocumentType,
              decoration: const InputDecoration(
                labelText: 'Tipo documental',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem<String?>(value: null, child: Text('Todos')),
                DropdownMenuItem<String?>(
                  value: '01',
                  child: Text('Facturas (01)'),
                ),
                DropdownMenuItem<String?>(
                  value: '06',
                  child: Text('Notas de Crédito (06)'),
                ),
              ],
              onChanged: (value) {
                setState(() => _selectedDocumentType = value);
                _fetchReport();
              },
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value: _includeInvalidated,
                onChanged: (value) {
                  setState(() => _includeInvalidated = value);
                  _fetchReport();
                },
              ),
              const Text('Incluir anuladas'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow(BuildContext context, FiscalSalesReportSummary s) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _KpiCard(
          label: 'Ventas Gravadas',
          value: _fmtHnl(s.netTaxedSales),
          color: Colors.blue.shade700,
        ),
        _KpiCard(
          label: 'ISV 15%',
          value: _fmtHnl(s.netIsv15),
          color: Colors.indigo.shade700,
        ),
        _KpiCard(
          label: 'ISV 18%',
          value: _fmtHnl(s.netIsv18),
          color: Colors.deepPurple.shade700,
        ),
        _KpiCard(
          label: 'Notas de Crédito (${s.creditNotesIssuedCount})',
          value: _fmtHnl(s.creditNotesTotal),
          color: Colors.orange.shade800,
        ),
        _KpiCard(
          label: 'Total Neto (${s.invoicesIssuedCount} fac.)',
          value: _fmtHnl(s.netTotal),
          color: Colors.green.shade700,
          highlighted: true,
        ),
      ],
    );
  }

  static String _fmtHnl(int cents) =>
      NumberFormatter.formatMoney(cents, AppCurrency.hnl);
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.color,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 185),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted ? color.withValues(alpha: 0.1) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlighted ? color : Colors.grey.shade300,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FiscalSalesTrinaGrid extends StatelessWidget {
  const _FiscalSalesTrinaGrid({required this.report});

  final FiscalSalesReport report;

  List<TrinaColumn> _buildColumns() {
    TrinaColumn moneyCol(String title, String field) => TrinaColumn(
      title: title,
      field: field,
      type: TrinaColumnType.number(format: '#,##0.00'),
      readOnly: true,
      width: 115,
      textAlign: TrinaColumnTextAlign.right,
      titleTextAlign: TrinaColumnTextAlign.right,
      formatter: (value) {
        final numVal = (value is num) ? value.toDouble() : 0.0;
        return 'HNL ${numVal.toStringAsFixed(2)}';
      },
    );

    return [
      TrinaColumn(
        title: 'Fecha',
        field: 'date',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 105,
      ),
      TrinaColumn(
        title: 'Tipo',
        field: 'documentType',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 95,
      ),
      TrinaColumn(
        title: 'N° Fiscal',
        field: 'fiscalNumber',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 175,
      ),
      TrinaColumn(
        title: 'CAI',
        field: 'cai',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 220,
      ),
      TrinaColumn(
        title: 'Cliente',
        field: 'clientName',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 190,
      ),
      TrinaColumn(
        title: 'RTN',
        field: 'buyerIdNumber',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 135,
      ),
      TrinaColumn(
        title: 'Estado',
        field: 'status',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 100,
      ),
      TrinaColumn(
        title: 'Factura Origen',
        field: 'sourceInvoiceFiscalNumber',
        type: TrinaColumnType.text(),
        readOnly: true,
        width: 165,
      ),
      moneyCol('Exento', 'exemptAmount'),
      moneyCol('Exonerado', 'exoneratedAmount'),
      moneyCol('Tasa Cero', 'zeroRatedAmount'),
      moneyCol('Gravado 15%', 'taxedBase15'),
      moneyCol('Gravado 18%', 'taxedBase18'),
      moneyCol('ISV 15%', 'isv15'),
      moneyCol('ISV 18%', 'isv18'),
      moneyCol('Descuento', 'totalDiscount'),
      moneyCol('Total', 'total'),
    ];
  }

  List<TrinaRow> _buildRows() {
    return report.rows.map((r) {
      return TrinaRow(
        cells: {
          'date': TrinaCell(value: DateTimeTool.formatddMMyy(r.date)),
          'documentType': TrinaCell(
            value: r.isCreditNote ? '06 - NC' : '01 - Factura',
          ),
          'fiscalNumber': TrinaCell(value: r.fiscalNumber),
          'cai': TrinaCell(value: r.cai),
          'clientName': TrinaCell(value: r.clientName),
          'buyerIdNumber': TrinaCell(value: r.buyerIdNumber),
          'status': TrinaCell(value: r.isInvalidated ? 'ANULADA' : 'EMITIDA'),
          'sourceInvoiceFiscalNumber': TrinaCell(
            value: r.sourceInvoiceFiscalNumber ?? '',
          ),
          'exemptAmount': TrinaCell(value: r.exemptAmount / 100.0),
          'exoneratedAmount': TrinaCell(value: r.exoneratedAmount / 100.0),
          'zeroRatedAmount': TrinaCell(value: r.zeroRatedAmount / 100.0),
          'taxedBase15': TrinaCell(value: r.taxedBase15 / 100.0),
          'taxedBase18': TrinaCell(value: r.taxedBase18 / 100.0),
          'isv15': TrinaCell(value: r.isv15 / 100.0),
          'isv18': TrinaCell(value: r.isv18 / 100.0),
          'totalDiscount': TrinaCell(value: r.totalDiscount / 100.0),
          'total': TrinaCell(value: r.total / 100.0),
        },
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return TrinaGrid(
      key: ValueKey('${report.rows.length}-${report.summary.netTotal}'),
      columns: _buildColumns(),
      rows: _buildRows(),
      mode: TrinaGridMode.readOnly,
      onLoaded: (event) {
        event.stateManager.setShowColumnFilter(true);
      },
      rowColorCallback: (rowColorContext) {
        final status = rowColorContext.row.cells['status']?.value?.toString();
        final docType =
            rowColorContext.row.cells['documentType']?.value?.toString();
        if (status == 'ANULADA') {
          return Colors.red.shade50;
        }
        if (docType != null && docType.startsWith('06')) {
          return Colors.amber.shade50;
        }
        return Colors.transparent;
      },
      configuration: const TrinaGridConfiguration(
        style: TrinaGridStyleConfig(
          rowHeight: 38,
          columnHeight: 42,
        ),
      ),
    );
  }
}
