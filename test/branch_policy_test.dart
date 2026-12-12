import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('BranchPolicy', () {
    const policy = BranchPolicy();

    test('solo root puede crear sucursales', () {
      expect(policy.creationDecision(authUserId: 'root').allowed, isTrue);

      for (final authUserId in [null, 'admin', 'root-admin', 'user-1']) {
        final decision = policy.creationDecision(authUserId: authUserId);
        expect(decision.allowed, isFalse);
        expect(decision.reason, isNotEmpty);
      }
    });

    test('enviar el mismo valor comercial no cuenta como cambio', () {
      for (final authUserId in [null, 'admin', 'root']) {
        for (final value in [true, false]) {
          final decision = policy.commerceChangeDecision(
            authUserId: authUserId,
            currentIsCommerce: value,
            requestedIsCommerce: value,
          );
          expect(decision.allowed, isTrue);
        }
      }

      expect(
        policy
            .commerceChangeDecision(
              authUserId: 'admin',
              currentIsCommerce: true,
              requestedIsCommerce: null,
            )
            .allowed,
        isTrue,
      );
    });

    test('solo root puede cambiar el carácter comercial', () {
      for (final current in [true, false]) {
        final requested = !current;

        expect(
          policy
              .commerceChangeDecision(
                authUserId: 'root',
                currentIsCommerce: current,
                requestedIsCommerce: requested,
              )
              .allowed,
          isTrue,
        );

        for (final authUserId in [null, 'admin', 'user-1']) {
          final decision = policy.commerceChangeDecision(
            authUserId: authUserId,
            currentIsCommerce: current,
            requestedIsCommerce: requested,
          );
          expect(decision.allowed, isFalse);
          expect(decision.reason, isNotEmpty);
        }
      }
    });

    test('isRootUser compara el id exacto', () {
      expect(policy.isRootUser('root'), isTrue);
      expect(policy.isRootUser('Root'), isFalse);
      expect(policy.isRootUser(null), isFalse);
    });
  });
}
