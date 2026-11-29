import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/elements/quantity_field.dart';

void main() {
  testWidgets(
    'QuantityField sincroniza cambios externos de initialValue',
    (tester) async {
      var initialValue = 3.0;
      late StateSetter rebuild;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return QuantityField(
                    initialValue: initialValue,
                    onChanged: (_) {},
                  );
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('3'), findsOneWidget);

      rebuild(() => initialValue = 1.0);
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
    },
  );
}
