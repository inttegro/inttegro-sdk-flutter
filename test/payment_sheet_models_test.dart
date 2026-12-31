import 'package:flutter_test/flutter_test.dart';
import 'package:inttegro_flutter/inttegro_flutter.dart';

void main() {
  group('PaymentSheetConfiguration', () {
    test('normalizes its bridge payload', () {
      final value = PaymentSheetConfiguration(
        orderId: '  or_test  ',
        title: '  Complete contribution  ',
        returnUrl: Uri.parse('merchant-app://inttegro-return'),
        appearance: const PaymentSheetAppearance(
          theme: PaymentSheetTheme.dark,
        ),
      ).toJson();

      expect(value['orderId'], 'or_test');
      expect(value['title'], 'Complete contribution');
      expect(value['returnURL'], 'merchant-app://inttegro-return');
      expect(value['appearance'], {'theme': 'dark'});
    });

    test('serializes a customer-selected amount Purchase Intent', () {
      final value = const PaymentSheetConfiguration(
        purchaseIntentId: '  sale_test  ',
      ).toJson();

      expect(value, {'purchaseIntentId': 'sale_test'});
    });

    test('requires exactly one checkout reference', () {
      expect(
        () => const PaymentSheetConfiguration().toJson(),
        throwsArgumentError,
      );
      expect(
        () => const PaymentSheetConfiguration(
          orderId: 'or_test',
          purchaseIntentId: 'sale_test',
        ).toJson(),
        throwsArgumentError,
      );
    });

    test('rejects invalid appearance values', () {
      expect(
        () => const PaymentSheetConfiguration(
          orderId: 'or_test',
          appearance: PaymentSheetAppearance(primaryColor: '#xyz'),
        ).toJson(),
        throwsArgumentError,
      );
    });

    test('rejects an empty title', () {
      expect(
        () => const PaymentSheetConfiguration(
          orderId: 'or_test',
          title: '   ',
        ).toJson(),
        throwsArgumentError,
      );
    });

    test('validates W3C trace context', () {
      const traceparent =
          '00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01';
      final value = const PaymentSheetConfiguration(
        orderId: 'or_test',
        telemetry: PaymentSheetTelemetry(traceparent: traceparent),
      ).toJson();

      expect(
        (value['telemetry']! as Map<String, Object>)['traceparent'],
        traceparent,
      );
      expect(
        () => const PaymentSheetConfiguration(
          orderId: 'or_test',
          telemetry: PaymentSheetTelemetry(
            traceparent:
                '00-00000000000000000000000000000000-00f067aa0ba902b7-01',
          ),
        ).toJson(),
        throwsArgumentError,
      );
    });

    test('serializes only payment-sheet feature overrides', () {
      final value = const PaymentSheetConfiguration(
        orderId: 'or_test',
        features: PaymentSheetFeatures(
          showLineItems: true,
          showReceiptDownload: true,
          allowPaymentMethodChange: false,
        ),
      ).toJson();

      expect(value['features'], {
        'showLineItems': true,
        'showReceiptDownload': true,
        'allowPaymentMethodChange': false,
      });
    });
  });

  test('decodes the shared result union', () {
    final result = PaymentSheetResult.fromJson({
      'type': 'failed',
      'occurredAt': '2026-10-16T10:00:00.000Z',
      'flowId': '550e8400-e29b-41d4-a716-446655440000',
      'sequence': 4,
      'order': _checkoutOrder,
      'failure': {
        'code': 'payment_failed',
        'message': 'Payment failed',
        'recoverable': false,
      },
    });

    expect(result, isA<PaymentSheetFailed>());
    expect((result as PaymentSheetFailed).failure.code, 'payment_failed');
    expect(result.order?.id, 'or_test');
    expect(result.sequence, 4);
  });

  test('decodes payment method changes without accepting a payment payload', () {
    PaymentSheetEvent change(Object method) => PaymentSheetEvent.fromJson({
      'type': 'change',
      'occurredAt': '2026-10-16T10:00:00.000Z',
      'flowId': '550e8400-e29b-41d4-a716-446655440000',
      'sequence': 3,
      'complete': false,
      'paymentMethod': method,
    });
    for (final method in ['card', 'google_pay', 'apple_pay', 'mobile_money', 'revolut_pay']) {
      expect(change(method).paymentMethod, method);
    }
    expect(() => change({'id': 'private'}), throwsFormatException);
  });

  test('decodes Order-backed lifecycle events independently of telemetry', () {
    final event = PaymentSheetEvent.fromJson({
      'type': 'paymentActionRequired',
      'occurredAt': '2026-10-16T10:00:00.000Z',
      'flowId': '550e8400-e29b-41d4-a716-446655440000',
      'sequence': 3,
      'order': _checkoutOrder,
      'action': {'type': 'confirmation'},
    });

    expect(event.type, PaymentSheetEventType.paymentActionRequired);
    expect(event.order?.id, 'or_test');
    expect(event.action?.type, CheckoutActionType.confirmation);
    expect(event.isTerminal, isFalse);
  });

  test('decodes privacy-safe telemetry events', () {
    final event = PaymentSheetTelemetryEvent.fromJson({
      'flowId': '550e8400-e29b-41d4-a716-446655440000',
      'sequence': 1,
      'name': 'inttegro.checkout.load.started',
      'timestamp': '2026-09-04T12:00:00.000Z',
      'retryAfterSeconds': 30,
    });

    expect(event.sequence, 1);
    expect(
      event.name,
      PaymentSheetTelemetryEventName.checkoutLoadStarted,
    );
    expect(event.retryAfterSeconds, 30);
    expect(
      () => PaymentSheetTelemetryEvent.fromJson({
        'flowId': '550e8400-e29b-41d4-a716-446655440000',
        'sequence': 1,
        'name': 'inttegro.checkout.load.started',
        'timestamp': '2026-09-04T12:00:00.000Z',
        'orderId': 'or_private',
      }),
      throwsFormatException,
    );

    final diagnostic = PaymentSheetTelemetryEvent.fromJson({
      'flowId': '550e8400-e29b-41d4-a716-446655440000',
      'sequence': 2,
      'name': 'inttegro.request.prepared',
      'timestamp': '2026-09-04T12:00:00.000Z',
      'operation': 'checkout.lookup',
    });
    expect(diagnostic.operation, PaymentSheetTelemetryOperation.checkoutLookup);
    expect(diagnostic.name, PaymentSheetTelemetryEventName.requestPrepared);

    final payDiagnostic = PaymentSheetTelemetryEvent.fromJson({
      'flowId': '550e8400-e29b-41d4-a716-446655440000',
      'sequence': 3,
      'name': 'inttegro.request.prepared',
      'timestamp': '2026-09-04T12:00:00.000Z',
      'operation': 'checkout.pay',
    });
    expect(
      payDiagnostic.operation,
      PaymentSheetTelemetryOperation.checkoutPay,
    );
    final credentials = {
      'flowId': '550e8400-e29b-41d4-a716-446655440000',
      'sequence': 4,
      'name': 'inttegro.request.prepared',
      'timestamp': '2026-09-04T12:00:00.000Z',
      'operation': 'checkout.payment_credentials',
    };
    expect(
      PaymentSheetTelemetryEvent.fromJson(credentials).operation,
      PaymentSheetTelemetryOperation.checkoutPaymentCredentials,
    );
    expect(
      PaymentSheetTelemetryEvent.fromJson({
        ...credentials,
        'operation': 'checkout.stripe_intent',
      }).operation,
      PaymentSheetTelemetryOperation.checkoutStripeIntent,
    );
    for (final field in ['client_secret', 'authentication_token', 'payment_credentials']) {
      expect(
        () => PaymentSheetTelemetryEvent.fromJson({...credentials, field: 'private'}),
        throwsFormatException,
      );
    }
  });
}

const _checkoutOrder = <String, Object>{
  'id': 'or_test',
  'status': 'requires_action',
  'merchant': {'displayName': 'Acme'},
  'amount': {'value': 1500, 'currency': 'ghs'},
  'lineItems': <Object>[],
  'documents': <String, Object>{},
};
