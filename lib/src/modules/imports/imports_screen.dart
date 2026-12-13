import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/imports/cubit/imports_cubit.dart';
import 'package:kardex_app_front/src/modules/imports/cubit/imports_state.dart';
import 'package:kardex_app_front/src/modules/imports/dialogs/import_preview_dialog.dart';
import 'package:kardex_app_front/src/modules/imports/dialogs/import_result_dialog.dart';
import 'package:kardex_app_front/src/modules/imports/dialogs/json_inventory_guide_dialog.dart';
import 'package:kardex_app_front/src/modules/imports/tools/csv_date_normalizer.dart';
import 'package:kardex_app_front/src/modules/imports/tools/import_templates.dart';
import 'package:kardex_app_front/src/modules/imports/widgets/import_option_card.dart';
import 'package:kardex_app_front/src/tools/exports/csv_export_tool.dart';
import 'package:kardex_app_front/widgets/menu_app_bar.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

const int _maxFileSizeBytes = 10 * 1024 * 1024;

class ImportsScreen extends StatelessWidget {
  const ImportsScreen({super.key});

  static final accessName = Modules.settings.name;

  @override
  Widget build(BuildContext context) {
    return Gate(
      filters: [
        RootUserGateFilter(
          fallback: Scaffold(
            appBar: AppBar(title: const Text("Importaciones CSV")),
            body: const Center(
              child: Text("Solo el usuario root puede acceder a las importaciones."),
            ),
          ),
        ),
        RolePermissionGateFilter(
          permissions: const [Modules.settings],
          fallback: Scaffold(
            appBar: AppBar(title: const Text("Importaciones CSV")),
            body: const Center(
              child: Text("No tienes permisos para acceder a las importaciones."),
            ),
          ),
        ),
      ],
      child: BlocProvider(
        create: (context) => ImportsCubit(
          importsRepository: context.read<ImportsRepository>(),
          clientsRepository: context.read<ClientsRepository>(),
          suppliersRepository: context.read<SuppliersRepository>(),
        ),
        child: const _ImportsView(),
      ),
    );
  }
}

class _ImportsView extends StatelessWidget {
  const _ImportsView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportsCubit, ImportsState>(
      builder: (context, state) {
        final loadingState = state is ImportsLoading ? state : null;
        final isExporting = state is ImportsExportLoading;

        return Scaffold(
          appBar: const MenuAppBar(title: "Importaciones CSV"),
          body: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 28),
                    children: [
                      const _HeaderBanner(),
                      const MenuSectionDivider(
                        title: "Inventario",
                        isFirst: true,
                      ),
                      _buildCard(context, ImportType.initialInventory, loadingState),
                      _buildCard(context, ImportType.inventory, loadingState),
                      _buildCard(context, ImportType.branchInventory, loadingState),
                      _buildCard(context, ImportType.jsonInventory, loadingState),
                      _ExportInventoryJsonCard(
                        isBusy: isExporting,
                        onExport: () => _exportInventoryJson(context),
                      ),
                      const MenuSectionDivider(title: "Catálogos"),
                      _buildCard(context, ImportType.clients, loadingState),
                      _buildCard(context, ImportType.suppliers, loadingState),
                      const MenuSectionDivider(title: "Cuentas por Pagar"),
                      _buildCard(context, ImportType.accountsPayable, loadingState),
                    ],
                  ),
                ),
              ),
              if (loadingState != null) _LoadingOverlay(type: loadingState.type),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCard(
    BuildContext context,
    ImportType type,
    ImportsLoading? loadingState,
  ) {
    final config = _ImportCardConfig.forType(type);
    final template = ImportTemplates.forType(type);
    final isBusy = loadingState?.type == type;
    final isJson = type == ImportType.jsonInventory;

    return ImportOptionCard(
      title: config.title,
      description: config.description,
      columns: template.columns,
      icon: config.icon,
      accentColor: config.accentColor,
      badgeLabel: config.badgeLabel,
      warning: config.warning,
      structureLabel: isJson ? "Campos del JSON" : "Columnas del CSV",
      importButtonLabel: isJson ? "Importar JSON" : "Importar CSV",
      isBusy: isBusy,
      onImport: () => _pickAndImport(context, type),
      onDownloadTemplate: () => _downloadTemplate(context, type),
      onShowGuide: isJson ? () => showJsonInventoryGuideDialog(context) : null,
      guideButtonLabel: "Ver guía y JSON de muestra",
    );
  }

  Future<void> _pickAndImport(BuildContext context, ImportType type) async {
    final cubit = context.read<ImportsCubit>();
    if (cubit.state is ImportsLoading || cubit.state is ImportsExportLoading) {
      return;
    }

    final authCubit = getIt<AuthCubit>();
    final currentBranch = authCubit.currentBranch;
    final requiresBranch = type != ImportType.suppliers;

    if (requiresBranch && currentBranch == null) {
      await DialogManager.showErrorDialog(
        context,
        "Selecciona una sucursal antes de realizar una importación.",
      );
      return;
    }

    final config = _ImportCardConfig.forType(type);
    final branchId = authCubit.currentBranchId;
    final branchName = requiresBranch ? currentBranch?.name : null;
    final isJson = type == ImportType.jsonInventory;
    final expectedExtension = isJson ? "json" : "csv";

    FilePickerResult? pickerResult;

    try {
      pickerResult = await FilePicker.pickFiles(
        dialogTitle: "Seleccionar ${config.title} (${expectedExtension.toUpperCase()})",
        type: FileType.custom,
        allowedExtensions: [expectedExtension],
        withData: true,
      );
    } catch (error) {
      if (!context.mounted) return;
      await DialogManager.showErrorDialog(
        context,
        "No se pudo abrir el selector de archivos: $error",
      );
      return;
    }

    if (pickerResult == null || pickerResult.files.isEmpty) {
      return;
    }

    final file = pickerResult.files.single;
    final bytes = file.bytes;

    if (bytes == null) {
      if (!context.mounted) return;
      await DialogManager.showErrorDialog(
        context,
        "No se pudo leer el archivo seleccionado.",
      );
      return;
    }

    if (file.size > _maxFileSizeBytes) {
      if (!context.mounted) return;
      await DialogManager.showErrorDialog(
        context,
        "El archivo supera el tamaño máximo permitido de 10 MB.",
      );
      return;
    }

    if (!file.name.toLowerCase().endsWith(".$expectedExtension")) {
      if (!context.mounted) return;
      await DialogManager.showErrorDialog(
        context,
        "El archivo debe ser de formato .$expectedExtension.",
      );
      return;
    }

    if (!context.mounted) return;

    final effectiveBytes = type == ImportType.accountsPayable
        ? normalizeAccountsPayableCsvDates(bytes)
        : bytes;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  SizedBox(width: 16),
                  Text(
                    "Analizando archivo...",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final preview = await cubit.previewFile(
      type: type,
      bytes: effectiveBytes,
      fileName: file.name,
      branchId: branchId,
    );

    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    if (!context.mounted) return;

    if (preview == null) {
      final state = cubit.state;
      final message = state is ImportsError
          ? state.message
          : "No se pudo analizar el archivo ${expectedExtension.toUpperCase()}.";
      await ImportResultDialog.showError(context, message: message);
      return;
    }

    final confirmed = await ImportPreviewDialog.show(
      context,
      title: config.title,
      fileName: file.name,
      fileSizeBytes: file.size,
      branchName: branchName,
      icon: config.icon,
      accentColor: config.accentColor,
      preview: preview,
      warning: config.warning,
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final result = await cubit.importFile(
      type: type,
      bytes: effectiveBytes,
      fileName: file.name,
      branchId: branchId,
    );

    if (!context.mounted) {
      return;
    }

    if (result != null) {
      await ImportResultDialog.showSuccess(
        context,
        title: config.title,
        result: result,
      );
      return;
    }

    final state = cubit.state;
    final message = state is ImportsError ? state.message : "No se pudo completar la importación.";

    await ImportResultDialog.showError(context, message: message);
  }

  Future<void> _downloadTemplate(BuildContext context, ImportType type) async {
    final template = ImportTemplates.forType(type);

    try {
      final savedPath = type == ImportType.jsonInventory
          ? await ImportTemplates.saveJsonContent(
              fileName: template.fileName,
              content: template.content,
              dialogTitle: "Guardar plantilla JSON",
            )
          : await CsvExportTool.saveCsvContent(
              fileName: template.fileName,
              content: template.content,
            );

      if (!context.mounted || savedPath == null) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text("Plantilla ${template.fileName} descargada."),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      await DialogManager.showErrorDialog(
        context,
        "No se pudo descargar la plantilla: $error",
      );
    }
  }

  Future<void> _exportInventoryJson(BuildContext context) async {
    final cubit = context.read<ImportsCubit>();
    if (cubit.state is ImportsLoading || cubit.state is ImportsExportLoading) {
      return;
    }

    final authCubit = getIt<AuthCubit>();
    final currentBranch = authCubit.currentBranch;
    if (currentBranch == null) {
      await DialogManager.showErrorDialog(
        context,
        "Selecciona una sucursal antes de exportar el inventario.",
      );
      return;
    }

    final branchId = authCubit.currentBranchId;
    final bytes = await cubit.exportInventoryJson(branchId);

    if (!context.mounted) return;

    if (bytes == null) {
      final state = cubit.state;
      final message = state is ImportsExportError
          ? state.message
          : "No se pudo exportar el inventario JSON.";
      await DialogManager.showErrorDialog(context, message);
      return;
    }

    try {
      final fileName = "inventory_$branchId.json";
      final savedPath = await ImportTemplates.saveJsonBytes(
        fileName: fileName,
        bytes: bytes,
        dialogTitle: "Exportar inventario (JSON)",
      );

      if (!context.mounted || savedPath == null) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text("Inventario exportado en $fileName."),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      await DialogManager.showErrorDialog(
        context,
        "No se pudo guardar el archivo JSON: $error",
      );
    }
  }
}

class _ImportCardConfig {
  const _ImportCardConfig({
    required this.title,
    required this.description,
    required this.badgeLabel,
    required this.icon,
    required this.accentColor,
    required this.warning,
  });

  final String title;
  final String description;
  final String badgeLabel;
  final IconData icon;
  final Color accentColor;
  final String? warning;

  static _ImportCardConfig forType(ImportType type) {
    return switch (type) {
      ImportType.initialInventory => const _ImportCardConfig(
        title: "Inventario inicial",
        description:
            "Carga productos con su stock, costo y precios iniciales. "
            "Ideal para aperturar una sucursal.",
        badgeLabel: "Una vez por sucursal",
        icon: Icons.inventory_2_rounded,
        accentColor: AppThemeTokens.warning,
        warning:
            "Solo debe usarse en una sucursal sin inventario. Crea productos, "
            "stock y el documento de inventario inicial; no se puede repetir.",
      ),
      ImportType.inventory => const _ImportCardConfig(
        title: "Importar inventario",
        description: "Carga productos y existencias adicionales en la sucursal activa.",
        badgeLabel: "Agrega stock",
        icon: Icons.add_box_rounded,
        accentColor: AppThemeTokens.teal,
        warning:
            "Crea productos nuevos y carga existencias. No actualiza productos "
            "existentes ni detecta códigos duplicados.",
      ),
      ImportType.branchInventory => const _ImportCardConfig(
        title: "Importar a sucursal",
        description:
            "Carga existencias, costos y precios en la sucursal activa para "
            "productos que ya existen en el catálogo.",
        badgeLabel: "Productos existentes",
        icon: Icons.store_mall_directory_rounded,
        accentColor: Color(0xFF0284C7),
        warning:
            "Identifica productos existentes por 'code' (o 'name' + 'brandName'). "
            "No crea productos nuevos y requiere que el producto no tenga existencias previas en esta sucursal.",
      ),
      ImportType.jsonInventory => const _ImportCardConfig(
        title: "Inventario Completo (JSON)",
        description:
            "Carga productos completos con variantes, ejes, unidades extra, "
            "imágenes, stock, costos y precios desde un archivo JSON.",
        badgeLabel: "JSON / Variantes",
        icon: Icons.data_object_rounded,
        accentColor: Color(0xFF0D9488),
        warning:
            "Soporta productos simples y productos con variantes. Descarga la "
            "plantilla JSON de ejemplo o exporta el inventario de una sucursal como base.",
      ),
      ImportType.clients => const _ImportCardConfig(
        title: "Importar clientes",
        description: "Carga el directorio de clientes, límites de crédito y saldos iniciales.",
        badgeLabel: "Catálogo",
        icon: Icons.people_alt_rounded,
        accentColor: AppThemeTokens.info,
        warning:
            "Crea clientes nuevos. Verifica que las cédulas no estén duplicadas "
            "antes de importar.",
      ),
      ImportType.suppliers => const _ImportCardConfig(
        title: "Importar proveedores",
        description: "Carga el directorio de proveedores con sus datos de contacto.",
        badgeLabel: "Catálogo",
        icon: Icons.local_shipping_rounded,
        accentColor: AppThemeTokens.indigo,
        warning:
            "Crea proveedores nuevos. Verifica que no estén duplicados antes "
            "de importar.",
      ),
      ImportType.accountsPayable => const _ImportCardConfig(
        title: "Importar cuentas por pagar",
        description:
            "Carga facturas y saldos pendientes a proveedores. Crea proveedores nuevos automáticamente si no existen.",
        badgeLabel: "Proveedores",
        icon: Icons.request_quote_rounded,
        accentColor: Color(0xFFD97706),
        warning:
            "Los documentos se registrarán en la sucursal activa como gastos de proveedor. Usa fechas YYYY-MM-DD o DD/MM/YYYY.",
      ),
    };
  }
}

class _HeaderBanner extends StatelessWidget {
  const _HeaderBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppThemeTokens.borderRadiusLg,
        boxShadow: AppThemeTokens.subtleCardShadow(),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: AppThemeTokens.borderRadiusMd,
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: const Icon(
              Icons.cloud_upload_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Carga masiva desde CSV",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Importa inventario, clientes y proveedores. Usa las "
                  "plantillas para asegurar el formato correcto.",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeaderChip(icon: Icons.code_rounded, label: "UTF-8"),
                    _HeaderChip(
                      icon: Icons.table_chart_rounded,
                      label: "CSV",
                    ),
                    _HeaderChip(
                      icon: Icons.data_usage_rounded,
                      label: "Máx. 10 MB",
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: AppThemeTokens.borderRadiusFull,
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay({required this.type});

  final ImportType type;

  @override
  Widget build(BuildContext context) {
    final title = _ImportCardConfig.forType(type).title;

    return Positioned.fill(
      child: Stack(
        children: [
          ModalBarrier(
            dismissible: false,
            color: Colors.black.withValues(alpha: 0.18),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppThemeTokens.borderRadiusLg,
                boxShadow: AppThemeTokens.dialogShadow(),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    "Importando $title...",
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "No cierres esta pantalla",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportInventoryJsonCard extends StatelessWidget {
  const _ExportInventoryJsonCard({
    required this.isBusy,
    required this.onExport,
  });

  final bool isBusy;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    const accentColor = Color(0xFF0F766E);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppThemeTokens.cardBg,
        borderRadius: AppThemeTokens.borderRadiusLg,
        border: Border.all(color: AppThemeTokens.borderLight),
        boxShadow: AppThemeTokens.subtleCardShadow(accent: accentColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: AppThemeTokens.borderRadiusMd,
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.22),
                ),
              ),
              child: const Icon(
                Icons.file_download_rounded,
                color: accentColor,
                size: 25,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          "Exportar Inventario (JSON)",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      AppStatusBadge(
                        label: "Respaldo JSON",
                        color: accentColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "Descarga el inventario completo de la sucursal activa "
                    "en formato JSON (productos, variantes, imágenes, unidades "
                    "extra, stock, costos y precios).",
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: isBusy ? null : onExport,
                    icon: isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      isBusy ? "Exportando..." : "Exportar Inventario (JSON)",
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
