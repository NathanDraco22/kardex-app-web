import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_app_front/src/tools/tutorials/core/app_tutorial.dart';
import 'package:kardex_app_front/src/tools/tutorials/core/tutorial_target_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import 'home_tutorial_keys.dart';

/// Tutorial manual de la pantalla de inicio.
///
/// Recorre la sucursal activa, la búsqueda rápida, la cuenta del usuario y cada
/// módulo raíz disponible según la sucursal y los permisos.
class HomeTutorial implements AppTutorial {
  HomeTutorial(this.keys);

  final HomeTutorialKeys keys;

  @override
  String get id => 'home';

  @override
  String get title => 'Inicio';

  @override
  List<TargetFocus> buildTargets(BuildContext context) {
    final isDesktop = context.isDesktop();
    final moduleAlign = isDesktop ? ContentAlign.right : ContentAlign.bottom;

    return [
      buildTutorialTarget(
        key: keys.branchKey,
        title: 'Sucursal activa',
        description:
            'Todas las operaciones se registran en la sucursal que ves aquí. Verifica que sea la correcta antes de vender o mover inventario.',
        align: moduleAlign,
      ),
      buildTutorialTarget(
        key: keys.quickSearchKey,
        title: 'Búsqueda rápida',
        description: 'Encuentra clientes, productos o facturas sin recorrer los módulos.',
        align: ContentAlign.bottom,
      ),
      buildTutorialTarget(
        key: keys.avatarKey,
        title: 'Tu cuenta',
        description:
            'Desde tu avatar puedes cambiar la contraseña, cambiar de sucursal, configurar la impresora de este equipo o cerrar sesión.',
        align: ContentAlign.bottom,
      ),
      ..._homeModuleCopies.map((module) {
        final key = keys.moduleKeys[module.id];
        if (key == null) {
          return null;
        }
        return buildTutorialTarget(
          key: key,
          title: module.title,
          description: module.description,
          align: moduleAlign,
        );
      }).whereType<TargetFocus>(),
      buildTutorialTarget(
        key: keys.shortcutsKey,
        title: 'Atajos',
        description: 'Guarda accesos directos a las pantallas que más usas para llegar más rápido.',
        align: context.isMobile() ? ContentAlign.top : ContentAlign.bottom,
      ),
    ].whereType<TargetFocus>().toList(growable: false);
  }

  /// Asegura que el objetivo esté visible antes de enfocarlo.
  Future<void> beforeFocus(TargetFocus target) async {
    final key = target.keyTarget;
    if (key == keys.branchKey) {
      await scrollTutorialTargetIntoView(
        target,
        alignment: 0,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
      return;
    }
    if (key == keys.quickSearchKey || key == keys.avatarKey || key == keys.shortcutsKey) {
      return;
    }
    await scrollTutorialTargetIntoView(target);
  }
}

class _HomeModuleCopy {
  const _HomeModuleCopy(this.id, this.title, this.description);

  final String id;
  final String title;
  final String description;
}

const _homeModuleCopies = [
  _HomeModuleCopy(
    'clients',
    'Clientes',
    'Directorio de clientes, saldos iniciales, búsqueda por cédula, mapa y grupos. Aquí Puedes crear clientes nuevos y editar los existentes.',
  ),
  _HomeModuleCopy(
    'suppliers',
    'Proveedores',
    'Directorio de proveedores, aqui puedes crear proveedores nuevos y editar los existentes.',
  ),
  _HomeModuleCopy(
    'products',
    'Catálogo de Productos',
    'Lista maestra de productos, la creacion de productos nuevos y la edición de los existentes, cambiar su nombre, categoría, unidad de medida, código de barras y foto.',
  ),
  _HomeModuleCopy(
    'commercial',
    'Comercio',
    'Aqui todo lo relacionado a Ventas, Cotizaciones, Facturas, Devoluciones, Arqueos.',
  ),
  _HomeModuleCopy(
    'pendingAccounts',
    'Cuentas por Cobrar',
    'Facturas pendientes por cobrar, Clientes con saldo pendiente, Estados de cuenta, ',
  ),
  _HomeModuleCopy(
    'inventory',
    'Inventario',
    'Configurar precios,Existencias actuales, entradas, salidas, transferencias entre bodegas y sucursales, ajustes de inventario, mermas y solicitudes de ajuste.',
  ),
  _HomeModuleCopy(
    'expenses',
    'Gastos',
    'Gastos operativos, compras a proveedores, cuentas por pagar, categorías y reportes.',
  ),
  _HomeModuleCopy(
    'finance',
    'Finanzas',
    'Resultados diarios, flujo de caja, estados de cuenta, facturas liquidadas, resumen diario y ejecutivo.',
  ),
  _HomeModuleCopy(
    'advancedTools',
    'Herramientas Avanzadas',
    'Funcionalidades Avanzadas',
  ),
  _HomeModuleCopy(
    'settings',
    'Configuraciones',
    'Usuarios, roles, sucursales, integraciones, y ajustes del sistema.',
  ),
];
