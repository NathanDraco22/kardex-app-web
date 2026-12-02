import 'package:material_ui/material_ui.dart';

import 'view_controller.dart';

class PurchaseEntryMediator
    extends InheritedNotifier<PurchaseEntryViewController> {
  const PurchaseEntryMediator({
    super.key,
    required super.child,
    required PurchaseEntryViewController viewController,
  }) : super(notifier: viewController);

  PurchaseEntryViewController get viewController => notifier!;

  static PurchaseEntryMediator of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<PurchaseEntryMediator>()!;
  }

  static PurchaseEntryViewController read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<PurchaseEntryMediator>();
    return (element?.widget as PurchaseEntryMediator).viewController;
  }

  static PurchaseEntryViewController watch(BuildContext context) {
    return of(context).viewController;
  }
}
