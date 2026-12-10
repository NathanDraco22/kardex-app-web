import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/cubit/read_admin_range_sales_flow_cubit.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/desktop/admin_range_sales_flow_report_desktop.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/mobile/admin_range_sales_flow_report_mobile.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/tablet/admin_range_sales_flow_report_tablet.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_business/kardex_business.dart';

class AdminRangeSalesFlowReportScreen extends StatelessWidget {
  const AdminRangeSalesFlowReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reportsRepository = context.read<ReportsRepository>();
    return BlocProvider(
      create: (context) => ReadAdminRangeSalesFlowCubit(
        reportsRepository: reportsRepository,
      )..loadReport(),
      child: const _RootScaffold(),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reporte de Ventas y Flujos'),
      ),
      body: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    if (context.isDesktop()) {
      return const AdminRangeSalesFlowReportDesktop();
    }
    if (context.isTablet()) {
      return const AdminRangeSalesFlowReportTablet();
    }
    return const AdminRangeSalesFlowReportMobile();
  }
}
