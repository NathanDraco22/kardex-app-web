import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/constants/feature_flags.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/core/access_manager.dart';
import 'package:kardex_app_front/src/modules/commercial/product_demand_vs_stock/product_demand_vs_stock_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/user_operations_results/user_operations_results_screen.dart';
import 'package:kardex_app_front/src/modules/finance/daily_operations_results/daily_operations_results_screen.dart';
import 'package:kardex_app_front/src/modules/finance/fiscal_sales_report/fiscal_sales_report_screen.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/range_finance_report_screen.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/admin_reports_menu.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/daily_summary/daily_summary_screen.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/executive_summary/executive_summary_screen.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_executive_report/admin_range_finance_report_screen.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/admin_range_sales_flow_report_screen.dart';
import 'package:kardex_app_front/admin_panel/admin_panel_screen.dart';
import 'package:kardex_app_front/src/modules/activation/activation_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/history_entry/history_entry_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/history_exit/history_exit_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/inventory_entry/view/inventory_entry_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/inventory_exit/view/inventory_exit_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/product_entry_history/product_entry_history_screen.dart';
import 'package:kardex_app_front/src/modules/shortcuts/shortcuts_menu_screen.dart';
import 'package:kardex_app_front/src/modules/suppliers_catalog/view/suppliers_catalog_screen.dart';
import 'package:kardex_app_front/widgets/dialogs/global_stock_search_modal.dart';
import 'package:kardex_app_front/src/modules/client_catalog/client_catalog_menu_screen.dart';
import 'package:kardex_app_front/src/modules/client_catalog/client_groups/client_groups_screen.dart';
import 'package:kardex_app_front/src/modules/client_catalog/client_list/view/client_catalog_screen.dart';
import 'package:kardex_app_front/src/modules/client_catalog/cllient_map/client_map_screen.dart';
import 'package:kardex_app_front/src/modules/client_catalog/initial_balance/view/initial_balance_screen.dart';
import 'package:kardex_app_front/src/modules/settings/view/api_keys/api_keys_screen.dart';
import 'package:kardex_app_front/src/modules/settings/view/app_settings/app_settings_screen.dart';
import 'package:kardex_app_front/src/modules/settings/bank_accounts/bank_accounts_screen.dart';

import 'package:kardex_app_front/src/modules/commercial/anon_invoices/anon_invoices_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/client_devolution/client_devolution_screen.dart';

import 'package:kardex_app_front/src/modules/commercial/current_proforma/current_proforma_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/client_invoices/client_invoices_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/commercial_menu_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/current_devolutions/current_devolutions_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/current_orders/current_orders_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/daily_anon_invoinces/daily_anon_invoices_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/devolutions/devolutions_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/daily_client_invoices/daily_client_invoices_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/daily_product_in_orders/daily_product_in_orders_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/daily_product_sales/daily_product_sales_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/daily_receipt/daily_receipt_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/credit_notes/credit_notes_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/invoice_cancellation_requests/view/invoice_cancellation_requests_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/receipt_cancellation_requests/view/receipt_cancellation_requests_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/cash_movements/cash_movements_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/view/shifts_view.dart';
import 'package:kardex_app_front/src/modules/commercial/devolution_history/devolution_history_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/invoice_history/invoice_history_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/invoice_by_product/invoice_by_product_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/pending_invoice/pending_invoice_screen.dart';

import 'package:kardex_app_front/src/modules/commercial/proforma/proforma_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/product_movements/view/commercial_product_movements_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/quotation_order_search/quotation_order_search_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/receipt_history/receipt_history_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/sale_terminal_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/view/users_arqueo_screen.dart';
import 'package:kardex_app_front/src/modules/finance/client_accounts/view/client_account_screen.dart';
import 'package:kardex_app_front/src/modules/finance/client_movements/view/client_movements_screen.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/modules/finance/detail_invoice_history/invoice_history_screen.dart';
import 'package:kardex_app_front/src/modules/finance/finances_menu_screen.dart';
import 'package:kardex_app_front/src/modules/finance/paid_invoices/paid_invoices_screen.dart';
import 'package:kardex_app_front/src/modules/finance/branch_daily_summary/branch_daily_summary_screen.dart';
import 'package:kardex_app_front/src/modules/finance/branch_executive_summary/branch_executive_summary_screen.dart';
import 'package:kardex_app_front/src/modules/home/view/home_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/adjustment_request_detail_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/adjustment_request_form_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/adjustment_request_list_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_form_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/list/purchase_entry_list_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/adjust_entry/adjust_entry_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/adjust_entry/history/adjust_entry_history_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/adjust_exit/history/adjust_exit_history_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/create_transfer/create_transfer_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/current_inventory/current_inventory_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/current_tranfers_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/expiration_logs/expiration_logs_screen.dart';

import 'package:kardex_app_front/src/modules/inventory/inventory_menu_screen.dart';

import 'package:kardex_app_front/src/modules/inventory/product_inventory_catalog/product_inventory_catalog_screen.dart';

import 'package:kardex_app_front/src/modules/login/login_screen.dart';
import 'package:kardex_app_front/src/modules/multi_branch_home/multibranch_home_screen.dart';
import 'package:kardex_app_front/src/modules/pending_accounts/pending_client_transactions/credit_session_transactions_screen.dart';
import 'package:kardex_app_front/src/modules/pending_accounts/invoice_payments/invoice_payments_menu_screen.dart';
import 'package:kardex_app_front/src/modules/pending_accounts/pending_accounts_menu_screen.dart';
import 'package:kardex_app_front/src/modules/pending_accounts/pending_client_transactions/pending_client_transactions_menu_screen.dart';
import 'package:kardex_app_front/src/modules/pending_accounts/unpaid_clients/unpaid_clients_screen.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_category/view/product_category_screen.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_list/view/product_list_screen.dart';
import 'package:kardex_app_front/src/modules/product_catalog/view/product_catalog_menu_screen.dart';
import 'package:kardex_app_front/src/modules/settings/view/branches/branches_screen.dart';

import 'package:kardex_app_front/src/modules/settings/view/settings_screen.dart';
import 'package:kardex_app_front/src/modules/product_catalog/units_and_scales/units_and_scales_screen.dart';
import 'package:kardex_app_front/src/modules/settings/view/roles/roles_screen.dart';
import 'package:kardex_app_front/src/modules/settings/view/users/users_screen.dart';
import 'package:kardex_app_front/src/modules/inactive/inactive_screen.dart';
import 'package:kardex_app_front/src/modules/splash/splash_screen.dart';

import 'package:kardex_app_front/src/modules/settings/view/integrations/integrations_screen.dart';
import 'package:kardex_app_front/src/modules/imports/imports_screen.dart';
import 'package:kardex_app_front/src/modules/expenses/accounts_payable/view/accounts_payable_screen.dart';
import 'package:kardex_app_front/src/modules/expenses/expenses_menu_screen.dart';
import 'package:kardex_app_front/src/modules/expenses/operative_expenses/view/operative_expenses_screen.dart';
import 'package:kardex_app_front/src/modules/expenses/supplier_expenses/view/supplier_expenses_view.dart';
import 'package:kardex_app_front/src/modules/expenses/expenses_reports/view/expenses_reports_view.dart';
import 'package:kardex_app_front/src/modules/expenses/expense_categories/view/expense_categories_view.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: "rootNavigatorKey");

class AppRouter {
  static GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      GoRoute(
        path: "/activation",
        name: "activation",
        builder: (context, state) => const ActivationScreen(),
      ),

      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      GoRoute(
        path: '/inactive',
        name: 'inactive',
        builder: (context, state) => const InactiveScreen(),
      ),

      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),

      GoRoute(
        path: '/multibranch-home',
        name: 'multibranch-home',
        builder: (context, state) => const MultibranchHomeScreen(),
      ),

      GoRoute(
        path: '/shortcuts',
        name: 'shortcuts',
        builder: (context, state) => const ShortcutsMenuScreen(),
      ),

      GoRoute(
        path: '/global-stock-search',
        name: 'global-stock-search',
        builder: (context, state) => const GlobalStockSearchModal(),
      ),

      GoRoute(
        path: '/admin-panel',
        name: 'admin-panel',
        builder: (context, state) => const AdminPanelScreen(),
        routes: [
          GoRoute(
            path: "admin-reports",
            name: "admin-reports",
            builder: (context, state) => const AdminReportsMenuScreen(),
            routes: [
              GoRoute(
                path: "daily-summary",
                name: "daily-summary",
                builder: (context, state) => const DailySummaryScreen(),
              ),
              GoRoute(
                path: "executive-summary",
                name: "executive-summary",
                builder: (context, state) => const ExecutiveSummaryScreen(),
              ),
              GoRoute(
                path: "range-report",
                name: "admin-range-finance-report",
                builder: (context, state) => const AdminRangeFinanceReportScreen(),
              ),
              GoRoute(
                path: "range-sales-flow",
                name: "admin-range-sales-flow-report",
                builder: (context, state) => const AdminRangeSalesFlowReportScreen(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/product-catalog',
        name: 'product-catalog',
        builder: (context, state) => const ProductCatalogMenuScreen(),
        routes: [
          GoRoute(
            path: "product-category",
            name: "product-category",
            builder: (context, state) => const ProductCategoryScreen(),
          ),
          GoRoute(
            path: "product-list",
            name: "product-list",
            builder: (context, state) => const ProductListScreen(),
          ),
          // Rutas heredadas: en Lite, Unidades y Escalas vive dentro de Inventario.
          GoRoute(
            path: "units-and-scales",
            redirect: (context, state) {
              final tab = state.uri.queryParameters["tab"];
              return tab == null ? "/inventory/units-and-scales" : "/inventory/units-and-scales?tab=$tab";
            },
          ),
          GoRoute(
            path: "units",
            name: "units",
            redirect: (context, state) => "/inventory/units-and-scales?tab=units",
          ),
          GoRoute(
            path: "unit-scales",
            name: "unit-scales",
            redirect: (context, state) {
              const tab = FeatureFlags.showUnitScales ? "scales" : "units";
              return "/inventory/units-and-scales?tab=$tab";
            },
          ),
        ],
      ),

      GoRoute(
        path: '/client-catalog',
        name: 'client-catalog',
        builder: (context, state) => const ClientCatalogMenuScreen(),
        routes: [
          GoRoute(
            path: "client-list",
            name: "client-list",
            builder: (context, state) => const ClientCatalogScreen(),
          ),
          GoRoute(
            path: "initial-balance",
            name: "initial-balance",
            builder: (context, state) => const InitialBalanceScreen(),
          ),
          GoRoute(
            path: "client-map",
            name: "client-map",
            builder: (context, state) => const ClientMapScreen(),
          ),
          GoRoute(
            path: "client-groups",
            name: "client-groups",
            builder: (context, state) => const ClientGroupsScreen(),
          ),
        ],
      ),

      GoRoute(
        path: '/suppliers-catalog',
        name: 'suppliers-catalog',
        builder: (context, state) => const SuppliersCatalogScreen(),
      ),

      GoRoute(
        path: '/commercial',
        name: 'commercial',
        redirect: (context, state) {
          final isCommerce = getIt<AuthCubit>().currentBranch?.isCommerce ?? true;
          if (!isCommerce) return '/home';
          return null;
        },
        builder: (context, state) => const CommercialMenuScreen(),
        routes: [
          GoRoute(
            path: "sale-terminal",
            name: "sale-terminal",
            redirect: (context, state) {
              if (!getIt.isRegistered<AppSettingsCubit>()) return null;
              final cubit = getIt<AppSettingsCubit>();
              if (cubit.currentSettings == null) return null;
              if (cubit.policy.canUseSaleTerminal) return null;
              return "/commercial";
            },
            builder: (context, state) => const SaleTerminalScreen(),
          ),

          GoRoute(
            path: "anon-invoice",
            name: "anon-invoice",
            builder: (context, state) => const AnonInvoicesScreen(),
          ),

          GoRoute(
            path: "devolutions",
            name: "devolutions",
            redirect: (context, state) {
              if (!getIt.isRegistered<AppSettingsCubit>()) return null;
              final cubit = getIt<AppSettingsCubit>();
              if (cubit.currentSettings == null) return null;
              if (cubit.policy.allowsDevolutions) return null;
              return "/commercial";
            },
            builder: (context, state) => const DevolutionsScreen(),
          ),

          GoRoute(
            path: "anon-devolution",
            name: "anon-devolution",
            redirect: (context, state) {
              if (getIt.isRegistered<AppSettingsCubit>()) {
                final cubit = getIt<AppSettingsCubit>();
                if (cubit.currentSettings != null && !cubit.policy.allowsDevolutions) {
                  return "/commercial";
                }
              }
              return "/commercial/devolutions";
            },
          ),

          GoRoute(
            path: "daily-invoice",
            name: "daily-invoice",
            builder: (context, state) => const DailyAnonInvoicesScreen(),
          ),

          GoRoute(
            path: "daily-client-invoices",
            name: "daily-client-invoices",
            builder: (context, state) => const DailyClientInvoicesScreen(),
          ),

          GoRoute(
            path: "daily-product-sales",
            name: "daily-product-sales",
            builder: (context, state) => const DailyProductSalesScreen(),
          ),

          GoRoute(
            path: "daily-product-in-orders",
            name: "daily-product-in-orders",
            builder: (context, state) => const DailyProductInOrdersScreen(),
          ),

          GoRoute(
            path: "invoice-history",
            name: "invoice-history",
            builder: (context, state) => const InvoiceHistoryScreen(),
          ),

          GoRoute(
            path: "invoices-by-product",
            name: "invoices-by-product",
            builder: (context, state) => const InvoiceByProductScreen(),
          ),

          GoRoute(
            path: "current-orders",
            name: "current-orders",
            builder: (context, state) => const CurrentOrdersScreen(),
          ),

          GoRoute(
            path: "sale-order",
            name: "sale-order",
            builder: (context, state) => const ClientInvoiceScreen(
              isOrder: true,
            ),
          ),

          GoRoute(
            path: "sale-order-wholesale",
            name: "sale-order-wholesale",
            builder: (context, state) => const ClientInvoiceScreen(
              isOrder: true,
              isWholesale: true,
            ),
          ),

          GoRoute(
            path: "client-invoice",
            name: "client-invoice",
            builder: (context, state) => const ClientInvoiceScreen(),
          ),

          GoRoute(
            path: "client-invoice-wholesale",
            name: "client-invoice-wholesale",
            builder: (context, state) => const ClientInvoiceScreen(
              isWholesale: true,
            ),
          ),

          GoRoute(
            path: "daily-receipt-history",
            name: "daily-receipt-history",
            builder: (context, state) => const DailyReceiptScreen(),
          ),

          GoRoute(
            path: "receipt-history",
            name: "receipt-history",
            builder: (context, state) => const ReceiptHistoryScreen(),
          ),

          GoRoute(
            path: "current-devolution",
            name: "current-devolution",
            redirect: (context, state) {
              if (!getIt.isRegistered<AppSettingsCubit>()) return null;
              final cubit = getIt<AppSettingsCubit>();
              if (cubit.currentSettings == null) return null;
              if (cubit.policy.allowsDevolutions) return null;
              return "/commercial";
            },
            builder: (context, state) => const CurrentDevolutionsScreen(),
          ),

          GoRoute(
            path: "client-devolution",
            name: "client-devolution",
            redirect: (context, state) {
              if (!getIt.isRegistered<AppSettingsCubit>()) return null;
              final cubit = getIt<AppSettingsCubit>();
              if (cubit.currentSettings == null) return null;
              if (cubit.policy.allowsDevolutions) return null;
              return "/commercial";
            },
            builder: (context, state) => const ClientDevolutionScreen(),
          ),

          GoRoute(
            path: "devolution-history",
            name: "devolution-history",
            redirect: (context, state) {
              if (!getIt.isRegistered<AppSettingsCubit>()) return null;
              final cubit = getIt<AppSettingsCubit>();
              if (cubit.currentSettings == null) return null;
              if (cubit.policy.allowsDevolutions) return null;
              return "/commercial";
            },
            builder: (context, state) => const DevolutionHistoryScreen(),
          ),

          GoRoute(
            path: "credit-notes",
            name: "credit-notes",
            builder: (context, state) => const CreditNotesScreen(),
          ),

          GoRoute(
            path: "invoice-cancellation-requests",
            name: RouteNames.invoiceCancellationRequests,
            builder: (context, state) => const InvoiceCancellationRequestsScreen(),
          ),

          GoRoute(
            path: "receipt-cancellation-requests",
            name: RouteNames.receiptCancellationRequests,
            builder: (context, state) => const ReceiptCancellationRequestsScreen(),
          ),

          GoRoute(
            path: "shifts",
            name: "shifts",
            builder: (context, state) => const ShiftsScreen(),
          ),

          GoRoute(
            path: "cash-movements",
            name: RouteNames.cashMovements,
            builder: (context, state) => const CashMovementsScreen(),
          ),

          GoRoute(
            path: "user-operations-results",
            name: "user-operations-results",
            builder: (context, state) => const UserOperationsResultsScreen(),
          ),

          GoRoute(
            path: "users-arqueo",
            name: RouteNames.usersArqueo,
            builder: (context, state) => const UsersArqueoScreen(),
          ),

          /*
          GoRoute(
            path: "product-price-setting",
            name: "product-price-setting",
            builder: (context, state) => const ProductPriceSettingScreen(),
          ),
*/
          GoRoute(
            path: "product-movements",
            name: "commercial-product-movements",
            builder: (context, state) => const CommercialProductMovementsScreen(),
          ),
          GoRoute(
            path: "proforma-history",
            name: "proforma-history",
            builder: (context, state) => const CurrentProformaScreen(),
          ),
          GoRoute(
            path: "proforma",
            name: "proforma",
            builder: (context, state) => const ProformaScreen(),
          ),

          GoRoute(
            path: "proforma-wholesale",
            name: "proforma-wholesale",
            builder: (context, state) => const ProformaScreen(
              isWholesale: true,
            ),
          ),
          GoRoute(
            path: "product-demand-vs-stock",
            name: "product-demand-vs-stock",
            builder: (context, state) => const ProductDemandVsStockScreen(),
          ),
          GoRoute(
            path: "quotation-order-search",
            name: "quotation-order-search",
            builder: (context, state) => const QuotationOrderSearchScreen(),
          ),
        ],
      ),

      GoRoute(
        path: '/pending-accounts',
        name: 'pending-accounts',
        redirect: (context, state) {
          final isCommerce = getIt<AuthCubit>().currentBranch?.isCommerce ?? true;
          if (!isCommerce) return '/home';
          return null;
        },
        builder: (context, state) => const PendingAccountsMenuScreen(),
        routes: [
          GoRoute(
            path: "pending-invoices",
            name: "pending-invoices",
            builder: (context, state) => const PendingInvoiceScreen(),
          ),
          GoRoute(
            path: "pending-client-transactions",
            name: "pending-client-transactions",
            builder: (context, state) => const PendingClientTransactionsMenuScreen(),
            routes: [
              GoRoute(
                path: "credit-session-transactions",
                name: "credit-session-transactions",
                builder: (context, state) {
                  final client = state.extra as ClientInDb;
                  return CreditSessionTransactionsScreen(client: client);
                },
              ),
            ],
          ),
          GoRoute(
            path: "unpaid-clients",
            name: "unpaid-clients",
            builder: (context, state) => const UnpaidClientsScreen(),
          ),
          GoRoute(
            path: "abonos-por-factura",
            name: "abonos-por-factura",
            builder: (context, state) => const InvoicePaymentsMenuScreen(),
          ),
        ],
      ),

      GoRoute(
        path: '/inventory',
        name: 'inventory',
        builder: (context, state) => const InventoryMenuScreen(),
        routes: [
          GoRoute(
            path: "units-and-scales",
            name: "units-and-scales",
            redirect: (context, state) {
              if (!FeatureFlags.showUnitScales && state.uri.queryParameters["tab"] == "scales") {
                return "/inventory/units-and-scales?tab=units";
              }
              return null;
            },
            builder: (context, state) {
              final tab = state.uri.queryParameters["tab"];
              return UnitsAndScalesScreen(initialTab: tab == "scales" ? 1 : 0);
            },
          ),
          GoRoute(
            path: "current-inventory",
            name: "current-inventory",
            builder: (context, state) => const CurrentInventoryScreen(),
          ),

          GoRoute(
            path: "inventory-entry",
            name: "inventory-entry",
            builder: (context, state) => const InventoryEntryScreen(),
          ),

          GoRoute(
            path: "history-entry",
            name: "history-entry",
            builder: (context, state) => const HistoryEntryScreen(),
          ),

          GoRoute(
            path: "inventory-exit",
            name: "inventory-exit",
            builder: (context, state) => const InventoryExitScreen(),
          ),

          GoRoute(
            path: "history-exit",
            name: "history-exit",
            builder: (context, state) => const HistoryExitScreen(),
          ),

          GoRoute(
            path: "current-tranfers",
            name: "current-tranfers",
            builder: (context, state) => const CurrentTranfersScreen(),
          ),
          GoRoute(
            path: "create-transfer",
            name: "create-transfer",
            builder: (context, state) => const CreateTransferScreen(),
          ),

          /*
          GoRoute(
            path: "product-movements",
            name: "product-movements",
            builder: (context, state) => const ProductMovementsScreen(),
          ),
*/
          GoRoute(
            path: "product-entry-history",
            name: "product-entry-history",
            builder: (context, state) => const ProductEntryHistoryScreen(),
          ),

          GoRoute(
            path: "expiration-logs",
            name: "expiration-logs",
            builder: (context, state) => const ExpirationLogsScreen(),
          ),
          GoRoute(
            path: "adjust-entry",
            name: "adjust-entry",
            builder: (context, state) => const AdjustEntryScreen(),
          ),
          GoRoute(
            path: "adjustment-requests",
            name: RouteNames.adjustmentRequests,
            builder: (context, state) => const AdjustmentRequestListScreen(),
          ),
          GoRoute(
            path: "adjustment-requests/create",
            name: RouteNames.adjustmentRequestCreate,
            builder: (context, state) => const AdjustmentRequestFormScreen(),
          ),
          GoRoute(
            path: "adjustment-requests/:requestId",
            name: RouteNames.adjustmentRequestDetail,
            builder: (context, state) {
              final requestId = state.pathParameters['requestId'] ?? '';
              final extra = state.extra;
              return AdjustmentRequestDetailScreen(
                requestId: requestId,
                initialRequest: extra is AdjustmentRequestInDb ? extra : null,
              );
            },
          ),
          GoRoute(
            path: "adjustment-requests/:requestId/edit",
            name: RouteNames.adjustmentRequestEdit,
            builder: (context, state) {
              final requestId = state.pathParameters['requestId'] ?? '';
              final extra = state.extra;
              return AdjustmentRequestFormScreen(
                requestId: requestId,
                initialRequest: extra is AdjustmentRequestInDb ? extra : null,
              );
            },
          ),
          GoRoute(
            path: "purchase-entries",
            name: RouteNames.purchaseEntries,
            builder: (context, state) => const PurchaseEntryListScreen(),
          ),
          GoRoute(
            path: "purchase-entries/create",
            name: RouteNames.purchaseEntryCreate,
            builder: (context, state) => const PurchaseEntryFormScreen(),
          ),
          GoRoute(
            path: "purchase-entries/:purchaseEntryId/edit",
            name: RouteNames.purchaseEntryEdit,
            builder: (context, state) {
              final purchaseEntryId =
                  state.pathParameters['purchaseEntryId'] ?? '';
              final extra = state.extra;
              return PurchaseEntryFormScreen(
                purchaseEntryId: purchaseEntryId,
                initialEntry: extra is PurchaseEntryInDb ? extra : null,
              );
            },
          ),
          GoRoute(
            path: "history-adjust-entry",
            name: "history-adjust-entry",
            builder: (context, state) => const AdjustEntryHistoryScreen(),
          ),
          GoRoute(
            path: "history-adjust-exit",
            name: "history-adjust-exit",
            builder: (context, state) => const AdjustExitHistoryScreen(),
          ),
          /*
          GoRoute(
            path: "product-price-catalog",
            name: "product-price-catalog",
            builder: (context, state) => const ProductPriceCatalogScreen(),
          ),
*/
          GoRoute(
            path: "product-inventory-catalog",
            name: "product-inventory-catalog",
            builder: (context, state) => const ProductInventoryCatalogScreen(),
          ),
        ],
      ),

      /*
      GoRoute(
        path: "/advanced-tools",
        name: "advanced-tools",
        builder: (context, state) => const AdvancedToolsScreen(),
        routes: [
          GoRoute(
            path: "product-stats",
            name: "product-stats",
            builder: (context, state) => const ProductStatsScreen(),
          ),
          GoRoute(
            path: "sale-projection",
            name: "sale-projection",
            builder: (context, state) => const SaleProjectionScreen(),
          ),
        ],
      ),
*/
      GoRoute(
        path: "/finances",
        name: "finances",
        builder: (context, state) => const FinancesMenuScreen(),
        routes: [
          GoRoute(
            path: "client-accounts",
            name: "client-accounts",
            builder: (context, state) => const ClientAccountScreen(),
          ),
          GoRoute(
            path: "detail-invoice-history",
            name: "detail-invoice-history",
            builder: (context, state) => const DetailInvoiceHistoryScreen(),
          ),
          GoRoute(
            path: "paid-invoices",
            name: "paid-invoices",
            builder: (context, state) => const PaidInvoicesScreen(),
          ),
          GoRoute(
            path: "client-movements",
            name: "client-movements",
            builder: (context, state) {
              final client = state.extra as ClientInDb?;
              return ClientMovementsScreen(initialClient: client);
            },
          ),
          GoRoute(
            path: "branch-daily-summary",
            name: "branch-daily-summary",
            builder: (context, state) => const BranchDailySummaryScreen(),
          ),
          GoRoute(
            path: "branch-executive-summary",
            name: "branch-executive-summary",
            builder: (context, state) => const BranchExecutiveSummaryScreen(),
          ),
          GoRoute(
            path: "daily-operations-results",
            name: "daily-operations-results",
            builder: (context, state) => const DailyOperationsResultsScreen(),
          ),
          GoRoute(
            path: "finance-range-report",
            name: "finance-range-report",
            builder: (context, state) => const FinanceRangeReportScreen(),
          ),
          GoRoute(
            path: "fiscal-sales-report",
            name: "fiscal-sales-report",
            redirect: (context, state) {
              if (!getIt<AppSettingsCubit>()
                  .policy
                  .fiscalPolicy
                  .isFiscalEnabled) {
                return '/finances';
              }
              return null;
            },
            builder: (context, state) => const FiscalSalesReportScreen(),
          ),
        ],
      ),

      GoRoute(
        path: '/settings',
        name: 'settings',
        redirect: (context, state) {
          final authState = getIt<AuthCubit>().state;
          if (authState is! Authenticated) return '/login';
          if (!AccessManager().hasAccessTo(
            authState.session.user,
            Modules.settings.name,
          )) {
            return '/home';
          }
          return null;
        },
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: "users",
            name: "users",
            builder: (context, state) => const UsersScreen(),
          ),
          GoRoute(
            path: "roles",
            name: "roles",
            builder: (context, state) => const RolesScreen(),
          ),
          /*
          GoRoute(
            path: "product-price",
            name: "product-price",
            builder: (context, state) => const PriceToProductScreen(),
          ),
*/
          GoRoute(
            path: "branches",
            name: "branches",
            builder: (context, state) => const BranchesScreen(),
          ),
          GoRoute(
            path: "integrations",
            name: "integrations",
            builder: (context, state) => const IntegrationsScreen(),
          ),
          GoRoute(
            path: "imports",
            name: "imports",
            builder: (context, state) => const ImportsScreen(),
          ),
          GoRoute(
            path: "api-keys",
            name: "api_keys",
            builder: (context, state) => const ApiKeysScreen(),
          ),

          GoRoute(
            path: "app-settings",
            name: "app-settings",
            builder: (context, state) => const AppSettingsScreen(),
          ),
          GoRoute(
            path: "bank-accounts",
            name: RouteNames.bankAccounts,
            builder: (context, state) => const BankAccountsScreen(),
          ),
        ],
      ),

      GoRoute(
        path: '/expenses',
        name: 'expenses',
        builder: (context, state) => const ExpensesMenuScreen(),
        routes: [
          GoRoute(
            path: 'operative-expenses',
            name: 'operative-expenses',
            builder: (context, state) => const OperativeExpenseScreen(),
          ),
          GoRoute(
            path: 'supplier-expenses',
            name: 'supplier-expenses',
            builder: (context, state) => const SupplierExpenseScreen(),
          ),
          GoRoute(
            path: 'accounts-payable',
            name: RouteNames.accountsPayable,
            builder: (context, state) => const AccountsPayableScreen(),
          ),
          GoRoute(
            path: 'expenses-report',
            name: 'expenses-report',
            builder: (context, state) => const ExpensesReportScreen(),
          ),
          GoRoute(
            path: 'expense-categories',
            name: 'expense-categories',
            builder: (context, state) => const ExpenseCategoriesScreen(),
          ),
        ],
      ),
    ],
  );
}
