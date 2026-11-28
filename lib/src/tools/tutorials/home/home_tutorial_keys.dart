import 'package:material_ui/material_ui.dart';

/// Llaves que la pantalla de inicio conecta a sus widgets para el tutorial.
///
/// Las llaves de los módulos se identifican con el nombre del `HomeModuleId`
/// correspondiente: `clients`, `commercial`, `pendingAccounts`, etc.
class HomeTutorialKeys {
  final GlobalKey branchKey = GlobalKey();
  final GlobalKey quickSearchKey = GlobalKey();
  final GlobalKey avatarKey = GlobalKey();
  final GlobalKey shortcutsKey = GlobalKey();

  final Map<String, GlobalKey> moduleKeys = {
    'clients': GlobalKey(),
    'suppliers': GlobalKey(),
    'products': GlobalKey(),
    'commercial': GlobalKey(),
    'pendingAccounts': GlobalKey(),
    'inventory': GlobalKey(),
    'expenses': GlobalKey(),
    'finance': GlobalKey(),
    'advancedTools': GlobalKey(),
    'settings': GlobalKey(),
  };
}
