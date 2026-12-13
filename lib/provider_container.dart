import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_mode/app_mode_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/near_expiration/near_expiration_cubit.dart';
import 'package:kardex_app_front/cubits/shortcuts/shortcuts_cubit.dart';
import 'package:kardex_app_front/cubits/toast/toast_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/write_bank_account_cubit.dart';
import 'package:kardex_app_front/src/cubits/client_group_cubit/read_client_group_cubit.dart';
import 'package:kardex_app_front/src/cubits/client_group_cubit/write_client_group_cubit.dart';
import 'package:kardex_app_front/src/cubits/product_category_cubit/read_product_category_cubit.dart';
import 'package:kardex_app_front/src/cubits/product_category_cubit/write_product_category_cubit.dart';

import 'package:kardex_app_front/src/core/app_config_manager.dart';
import 'package:kardex_app_front/src/core/app_kardex_config.dart';
import 'package:kardex_app_front/src/core/session_manager.dart';
import 'package:kardex_business/kardex_business.dart';

class ProviderContainer extends StatelessWidget {
  const ProviderContainer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    KardexClient.initialize(AppKardexConfig());

    final clientDataSource = ClientsDataSource();
    final supplierDataSource = SuppliersDataSource();
    final productPriceDataSource = ProductPricesDataSource();
    final branchDataSource = BranchesDataSource();
    final productCateDataSource = ProductCategoriesDataSource();
    final unitDataSource = UnitsDataSource();
    final productDataSource = ProductsDataSource();
    final inventoryDataSource = InventoriesDataSource();
    final productSaleProfileDataSource = ProductSaleProfilesDataSource();
    final invoiceDataSource = InvoicesDataSource();
    final receiptDataSource = ReceiptsDataSource();
    final orderDataSource = OrdersDataSource();
    final usersDataSource = UsersDataSource();
    final userRolesDataSource = UserRolesDataSource();
    final authDataSource = AuthDataSource(sessionStore: SessionManager());
    final servinDataSource = ServinDataSource();
    final productTransactionDataSource = ProductTransactionsDataSource();
    final expirationLogsDataSource = ExpirationLogsDataSource();
    final devolutionDataSource = DevolutionsDataSource();
    final creditNotesDataSource = CreditNotesDataSource();
    final compositeDataSource = CompositeDataSource();
    final invoiceDevolutionDataSource = InvoiceDevolutionsDataSource();
    final clientTransDataSource = ClientTransactionsDataSource();
    final servinStatusDataSource = ServinStatusDataSource();
    final adminPanelDataSource = AdminPanelDataSource();
    final dailySummariesDataSource = DailySummariesDataSource();
    final executiveSummariesDataSource = ExecutiveSummariesDataSource();
    final productAccountsDataSource = ProductAccountsDataSource();
    final productStatsDataSource = ProductStatsDataSource();
    final transferDataSource = TransfersDataSource();
    final entryDocsDataSource = EntryDocsDataSource();
    final entryHistoryDataSource = EntryHistoriesDataSource();
    final exitDocsDatasource = ExitDocsDataSource();
    final exitHistoryDatasource = ExitHistoriesDataSource();
    final adjustEntryDatasource = AdjustEntriesDataSource();
    final adjustExitDatasource = AdjustExitsDataSource();
    final adjustmentRequestsDataSource = AdjustmentRequestsDataSource();
    final purchaseEntriesDataSource = PurchaseEntriesDataSource();
    final invoiceCancellationRequestsDataSource = InvoiceCancellationRequestsDataSource();
    final receiptCancellationRequestsDataSource = ReceiptCancellationRequestsDataSource();
    final integrationsDataSource = IntegrationsDataSource();
    final clientGroupsDataSource = ClientGroupDataSource();
    final reportsDataSource = ReportsDataSource();
    final expensesDataSource = ExpensesDataSource();
    final expenseCategoriesDataSource = ExpenseCategoriesDataSource();
    final holdSalesDataSource = HoldSalesDataSource();
    final appSettingsDataSource = AppSettingsDataSource();
    final unitScaleDataSource = UnitScalesDataSource();
    final importsDataSource = ImportsDataSource();
    final shiftsDataSource = ShiftsDataSource();
    final shiftCashMovementsDataSource = ShiftCashMovementsDataSource();
    final fiscalAuthorizationsDataSource =
        getIt.isRegistered<FiscalAuthorizationsDataSource>()
            ? getIt<FiscalAuthorizationsDataSource>()
            : FiscalAuthorizationsDataSource();
    final bankAccountsDataSource =
        getIt.isRegistered<BankAccountsDataSource>()
            ? getIt<BankAccountsDataSource>()
            : BankAccountsDataSource();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(
          create: (context) => ClientsRepository(clientDataSource),
        ),

        RepositoryProvider(
          create: (context) => SuppliersRepository(supplierDataSource),
        ),

        RepositoryProvider(
          create: (context) => ProductCategoriesRepository(productCateDataSource),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),

        RepositoryProvider(
          create: (context) => ProductPricesRepository(
            productPriceDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ProductsRepository(productDataSource),
        ),

        RepositoryProvider(
          create: (context) =>
              getIt.isRegistered<FiscalAuthorizationsRepository>()
                  ? getIt<FiscalAuthorizationsRepository>()
                  : FiscalAuthorizationsRepository(
                      fiscalAuthorizationsDataSource,
                    ),
        ),

        RepositoryProvider(
          create: (context) => EntryDocsRepository(entryDocsDataSource),
        ),

        RepositoryProvider(
          create: (context) => EntryHistoriesRepository(entryHistoryDataSource),
        ),

        RepositoryProvider(
          create: (context) => ExitDocsRepository(exitDocsDatasource),
        ),

        RepositoryProvider(
          create: (context) => ExitHistoriesRepository(exitHistoryDatasource),
        ),

        RepositoryProvider(
          create: (context) => BranchesRepository(branchDataSource),
        ),

        RepositoryProvider(
          create: (context) => UnitsRepository(unitDataSource),
        ),

        RepositoryProvider(
          create: (context) => UnitScalesRepository(unitScaleDataSource),
        ),

        RepositoryProvider(
          create: (context) => InventoriesRepository(inventoryDataSource),
        ),

        RepositoryProvider(
          create: (context) => ProductSaleProfilesRepository(
            productSaleProfileDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => InvoicesRepository(
            invoiceDataSource,
            invoiceDevolutionDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ReceiptsRepository(receiptDataSource),
        ),

        RepositoryProvider(
          create: (context) => OrdersRepository(orderDataSource),
        ),

        RepositoryProvider(
          create: (context) => UsersRepository(usersDataSource),
        ),

        RepositoryProvider(
          create: (context) => UserRolesRepository(userRolesDataSource),
        ),

        RepositoryProvider(
          create: (context) => AuthRepository(
            authDataSource,
            servinStatusDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ServinRepository(
            servinDataSource: servinDataSource,
            appConfigStore: AppConfigManager(),
          ),
        ),

        RepositoryProvider(
          create: (context) => ProductTransactionsRepository(
            productTransactionDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ExpirationLogsRepository(
            expirationLogsDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => DevolutionsRepository(
            devolutionDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => CompositeRepository(
            compositeDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => CreditNotesRepository(
            creditNotesDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ClientTransactionsRepository(
            clientTransDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => AdminPanelRepository(
            adminPanelDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => DailySummariesRepository(
            dailySummariesDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ExecutiveSummariesRepository(
            executiveSummariesDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ProductAccountsRepository(
            productAccountsDataSource,
          ),
        ),

        RepositoryProvider(
          create: (context) => ProductStatsRepository(
            productStatsDataSource,
          ),
        ),
        RepositoryProvider(
          create: (context) => TransfersRepository(
            transferDataSource,
          ),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) => AdjustEntriesRepository(
            adjustEntryDatasource,
          ),
        ),

        RepositoryProvider(
          create: (context) => AdjustExitsRepository(adjustExitDatasource),
        ),
        RepositoryProvider(
          create: (context) => AdjustmentRequestsRepository(
            adjustmentRequestsDataSource,
          ),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) => PurchaseEntriesRepository(
            purchaseEntriesDataSource,
          ),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) => InvoiceCancellationRequestsRepository(
            invoiceCancellationRequestsDataSource,
          ),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) => ReceiptCancellationRequestsRepository(
            receiptCancellationRequestsDataSource,
          ),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) => IntegrationsRepository(integrationsDataSource),
        ),
        RepositoryProvider(
          create: (context) => ClientGroupsRepository(clientGroupsDataSource),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) => ReportsRepository(reportsDataSource),
        ),
        RepositoryProvider(
          create: (context) => ExpensesRepository(expensesDataSource),
        ),
        RepositoryProvider(
          create: (context) => ExpenseCategoriesRepository(expenseCategoriesDataSource),
        ),
        RepositoryProvider(
          create: (context) => HoldSalesRepository(holdSalesDataSource),
        ),
        RepositoryProvider(
          create: (context) => AppSettingsRepository(appSettingsDataSource),
        ),
        RepositoryProvider(
          create: (context) => ImportsRepository(importsDataSource),
        ),
        RepositoryProvider(
          create: (context) => ShiftsRepository(shiftsDataSource),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) => ShiftCashMovementsRepository(shiftCashMovementsDataSource),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
        RepositoryProvider(
          create: (context) =>
              getIt.isRegistered<BankAccountsRepository>()
                  ? getIt<BankAccountsRepository>()
                  : BankAccountsRepository(bankAccountsDataSource),
          dispose: (repo) => repo.disposeReactiveRepo(),
        ),
      ],
      child: GlobalCubitProvider(
        child: child,
      ),
    );
  }
}

class GlobalCubitProvider extends StatefulWidget {
  const GlobalCubitProvider({super.key, required this.child});

  final Widget child;

  @override
  State<GlobalCubitProvider> createState() => _GlobalCubitProviderState();
}

class _GlobalCubitProviderState extends State<GlobalCubitProvider> {
  late final AuthCubit _authCubit;
  late final AppSettingsCubit _appSettingsCubit;
  late final ShiftCubit _shiftCubit;
  late final ReadClientGroupCubit _readClientGroupCubit;
  late final WriteClientGroupCubit _writeClientGroupCubit;
  late final ReadProductCategoryCubit _readProductCategoryCubit;
  late final WriteProductCategoryCubit _writeProductCategoryCubit;
  late final ReadBankAccountCubit _readBankAccountCubit;
  late final WriteBankAccountCubit _writeBankAccountCubit;

  @override
  void initState() {
    super.initState();
    final authRepo = context.read<AuthRepository>();
    final branchRepo = context.read<BranchesRepository>();
    final servinRepo = context.read<ServinRepository>();
    final clientGroupRepo = context.read<ClientGroupsRepository>();
    final appSettingsRepo = context.read<AppSettingsRepository>();
    final shiftsRepo = context.read<ShiftsRepository>();
    final productCategoryRepo = context.read<ProductCategoriesRepository>();
    final bankAccountsRepo = context.read<BankAccountsRepository>();

    _readBankAccountCubit = ReadBankAccountCubit(bankAccountsRepo);
    getIt.registerSingleton<ReadBankAccountCubit>(_readBankAccountCubit);

    _writeBankAccountCubit = WriteBankAccountCubit(bankAccountsRepo);
    getIt.registerSingleton<WriteBankAccountCubit>(_writeBankAccountCubit);

    _readClientGroupCubit = ReadClientGroupCubit(clientGroupRepo);
    getIt.registerSingleton<ReadClientGroupCubit>(_readClientGroupCubit);

    _writeClientGroupCubit = WriteClientGroupCubit(clientGroupRepo);
    getIt.registerSingleton<WriteClientGroupCubit>(_writeClientGroupCubit);

    _readProductCategoryCubit = ReadProductCategoryCubit(productCategoryRepo);
    getIt.registerSingleton<ReadProductCategoryCubit>(_readProductCategoryCubit);

    _writeProductCategoryCubit = WriteProductCategoryCubit(productCategoryRepo);
    getIt.registerSingleton<WriteProductCategoryCubit>(_writeProductCategoryCubit);

    _authCubit = AuthCubit(
      authRepository: authRepo,
      branchesRepository: branchRepo,
      servinRepository: servinRepo,
    );
    getIt.registerSingleton<AuthCubit>(_authCubit);

    _appSettingsCubit = AppSettingsCubit(appSettingsRepo);
    getIt.registerSingleton<AppSettingsCubit>(_appSettingsCubit);

    _shiftCubit = ShiftCubit(shiftsRepository: shiftsRepo);
    getIt.registerSingleton<ShiftCubit>(_shiftCubit);
  }

  @override
  void dispose() {
    getIt.unregister<ShiftCubit>();
    _shiftCubit.close();
    getIt.unregister<AuthCubit>();
    _authCubit.close();
    getIt.unregister<AppSettingsCubit>();
    _appSettingsCubit.close();
    getIt.unregister<WriteClientGroupCubit>();
    _writeClientGroupCubit.close();
    getIt.unregister<ReadClientGroupCubit>();
    _readClientGroupCubit.close();
    getIt.unregister<WriteProductCategoryCubit>();
    _writeProductCategoryCubit.close();
    getIt.unregister<ReadProductCategoryCubit>();
    _readProductCategoryCubit.close();
    getIt.unregister<WriteBankAccountCubit>();
    _writeBankAccountCubit.close();
    getIt.unregister<ReadBankAccountCubit>();
    _readBankAccountCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expirationLogRepo = context.read<ExpirationLogsRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => AppModeCubit()),
        BlocProvider(create: (context) => ShortcutsCubit()),
        BlocProvider(
          create: (context) => ToastCubit(
            expirationLogsRepository: expirationLogRepo,
          ),
        ),
        BlocProvider(
          create: (context) => NearExpirationCubit(
            expirationLogsRepository: expirationLogRepo,
          ),
        ),
        BlocProvider.value(value: _appSettingsCubit),
        BlocProvider.value(value: _shiftCubit),
        BlocProvider.value(value: _readClientGroupCubit),
        BlocProvider.value(value: _writeClientGroupCubit),
        BlocProvider.value(value: _readProductCategoryCubit),
        BlocProvider.value(value: _writeProductCategoryCubit),
        BlocProvider.value(value: _readBankAccountCubit),
        BlocProvider.value(value: _writeBankAccountCubit),
      ],
      child: widget.child,
    );
  }
}
