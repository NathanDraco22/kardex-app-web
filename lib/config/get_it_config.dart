import 'package:get_it/get_it.dart';
import 'package:kardex_app_front/src/services/thermal_printer_service.dart';
import 'package:kardex_business/kardex_business.dart';

final getIt = GetIt.instance;

void initServices() {
  if (!getIt.isRegistered<ThermalPrinterService>()) {
    getIt.registerLazySingleton<ThermalPrinterService>(() => ThermalPrinterService());
  }
  if (!getIt.isRegistered<FiscalAuthorizationsDataSource>()) {
    getIt.registerLazySingleton<FiscalAuthorizationsDataSource>(
      () => FiscalAuthorizationsDataSource(),
    );
  }
  if (!getIt.isRegistered<FiscalAuthorizationsRepository>()) {
    getIt.registerLazySingleton<FiscalAuthorizationsRepository>(
      () => FiscalAuthorizationsRepository(
        getIt<FiscalAuthorizationsDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<BankAccountsDataSource>()) {
    getIt.registerLazySingleton<BankAccountsDataSource>(
      () => BankAccountsDataSource(),
    );
  }
  if (!getIt.isRegistered<BankAccountsRepository>()) {
    getIt.registerLazySingleton<BankAccountsRepository>(
      () => BankAccountsRepository(
        getIt<BankAccountsDataSource>(),
      ),
    );
  }
}
