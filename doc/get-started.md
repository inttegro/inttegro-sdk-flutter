# Get started with Checkout

Create and finalize an Order on your backend, hand its public ID to Flutter, and
present Inttegro's native payment sheet.

Follow the [native installation steps](https://github.com/inttegro/inttegro-sdk-flutter/blob/v0.6.0/README.md#install) before building the app.

## Choose an import

Use the focused payment library for new payment screens:

```dart
import 'package:inttegro_flutter/payment_sheet.dart';
```

The original umbrella library remains available for compatibility:

```dart
import 'package:inttegro_flutter/inttegro_flutter.dart';
```

Both imports call the same native iOS or Android implementation. The focused
libraries only improve ownership, navigation, and generated API documentation;
they do not create competing payment flows.

## Create configuration

The application supplies a public Order ID and client-owned presentation
options. Merchant identity, amount, currency, line items, saved methods, and
shipping details come from Checkout and cannot be replaced by Flutter values.

```dart
final configuration = PaymentSheetConfiguration(
  orderId: checkout.orderId,
  returnUrl: Uri.parse('merchant-app://inttegro-return'),
  appearance: const PaymentSheetAppearance(
    primaryColor: '#0C4A3E',
  ),
  features: const PaymentSheetFeatures(
    showLineItems: true,
    showInvoiceDownload: true,
    showReceiptDownload: true,
  ),
);

await Inttegro.instance.initializePaymentSheet(configuration);
```

Initialization validates the bridge payload without retrieving Checkout or
starting payment. Call it again when the Order ID or presentation options
change. Never place an Inttegro merchant API key in a Flutter application.

### Start from a Buy link

If your backend returns a Buy link, pass its public Purchase Intent ID instead:

```dart
await Inttegro.instance.initializePaymentSheet(
  PaymentSheetConfiguration(
    purchaseIntentId: buyLink.purchaseIntentId,
    returnUrl: Uri.parse('merchant-app://inttegro-return'),
  ),
);
```

Supply exactly one reference. On **Continue**, the SDK prepares a finalized
Order from the payer's product, quantity, customer details and any selected
amount. The price sets the allowed range. Suggested amounts are shortcuts.
The Order can remain unpaid if the customer leaves before **Pay**.

## Choose a payment method

The native sheet shows a ready device wallet
first, then the preferred and local methods. If they match, the second slot
shows the next eligible method. In Ghana, Mobile Money precedes Card.
**More payment methods** reveals the remaining choices.

For a foreign invoice, the customer reviews the GHS debit before approving
Mobile Money. The invoice keeps its original currency. Customers enter card
details in the sheet or use the native form for another eligible method.
Their bank may require 3D Secure or a redirect. The SDK checks the Order
when the customer returns. Keep payment details and authentication data
inside the native SDK.

See the [payment sheet screenshots](https://studio.inttegro.dev/mobile/flutter#native-payment-sheet)
and [wallet and return setup](https://studio.inttegro.dev/mobile/flutter#configure-native-checkout).

Enabling `showLineItems` offers an Order summary without opening it for the
payer. If they choose to view the items, the native sheet expands to its
full-height detent as the summary is revealed.

## Present and interpret the result

```dart
final result = await Inttegro.instance.presentPaymentSheet();

switch (result) {
  case PaymentSheetCompleted(:final order):
    await merchantBackend.verifyAndFulfillOrder(order.id);
  case PaymentSheetCanceled(:final order):
    restoreCheckoutControls();
    if (order != null) preserveCheckoutContext(order.id);
  case PaymentSheetFailed(:final failure):
    recordTerminalFailure(failure.code);
    showPaymentUnavailable();
}
```

Recoverable collection failures remain inside the native sheet and do not
complete the Future. Even a completed result is client experience state: the
merchant backend must retrieve the owner-scoped Order and verify successful
payment before fulfillment.

## Rebuild the application

This package contains native plugins. Run dependency resolution and rebuild the
iOS or Android application after installation. Hot reload cannot add a newly
installed native plugin to an already running process.
