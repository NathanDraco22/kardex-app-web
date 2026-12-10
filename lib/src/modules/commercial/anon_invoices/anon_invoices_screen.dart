import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/cubits/write_invoice_cubit.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';

import 'view_controller.dart';
import 'web/anon_invoices_screen_web.dart';
import 'mobile/anon_invoices_screen_mobile.dart';

class AnonInvoicesScreen extends StatefulWidget {
  const AnonInvoicesScreen({super.key});

  @override
  State<AnonInvoicesScreen> createState() => _AnonInvoicesScreenState();
}

class _AnonInvoicesScreenState extends State<AnonInvoicesScreen> {
  late final AnonInvoiceViewController viewController;

  @override
  void initState() {
    super.initState();
    viewController = AnonInvoiceViewController();
    _preloadBankAccountsIfEnabled();
  }

  void _preloadBankAccountsIfEnabled() {
    final useBankAccounts = getIt.isRegistered<AppSettingsCubit>() &&
        getIt<AppSettingsCubit>().policy.useBankAccounts;
    if (useBankAccounts && getIt.isRegistered<ReadBankAccountCubit>()) {
      final bankCubit = getIt<ReadBankAccountCubit>();
      if (bankCubit.state is ReadBankAccountSuccess) {
        unawaited(bankCubit.refresh());
      } else {
        unawaited(bankCubit.loadAll(onlyActive: false));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoiceRepo = context.read<InvoicesRepository>();
    return ShortcutContainer(
      child: BlocProvider(
        create: (context) => WriteAnonInvoiceCubit(
          invoicesRepository: invoiceRepo,
          viewController: viewController,
        ),
        child: const _RootScaffold(),
      ),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobileOrTablet();

    if (isMobile) return const AnonInvoicesScreenMobile();

    return const AnonInvoicesScreenWeb();
  }
}
