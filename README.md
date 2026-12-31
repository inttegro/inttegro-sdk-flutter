# Inttegro Flutter

[API reference](https://flutter.inttegro.dev/v0.6.1/) ·
[Studio guide](https://studio.inttegro.dev/mobile/flutter)

Typed Flutter facade for Inttegro's native payment sheet. The sheet offers
eligible Mobile Money, cards, and local payment methods. Apple Pay or Google Pay
appears first when supported. Mobile Money collects GHS and shows a quote for a
foreign invoice. Customers enter card details inside the sheet. Other methods
can open a native form. A bank may require an app switch or redirect. The
SDK checks the Order before reporting success.

## Install

Run `flutter pub add inttegro_flutter:0.6.1` with Flutter 3.44 or later.
Rebuild the app after configuring the native dependencies.

### iOS

Use Xcode 26 or later and set the deployment target to iOS 16 or later in
Xcode and in `ios/Podfile`. Use CocoaPods for the plugin. Add the following line
inside the app target in the Podfile, then run `pod install` in `ios`.

```ruby
pod 'Inttegro', :git => 'https://github.com/inttegro/inttegro-sdk-ios.git', :tag => 'v0.5.1'
```

### Android

Set the app's minimum SDK to 26 or higher and compile against API 37.
Use Android Gradle plugin 9.1 or later. For a Flutter 3.44 project, set the
`com.android.application` version in `android/settings.gradle.kts` to `9.2.1`
and the Gradle wrapper in `android/gradle/wrapper/gradle-wrapper.properties`
to `9.6.1`. Extract the
[signed native Maven repository](https://github.com/inttegro/inttegro-sdk-android/releases/download/v0.5.1/inttegro-android-0.5.1-maven.zip)
into `android/` so it contains `android/inttegro-maven/com/inttegro/`.
Verify the download against the [release checksums](https://github.com/inttegro/inttegro-sdk-android/releases/download/v0.5.1/SHA256SUMS).

Add this repository to `allprojects.repositories` in `android/build.gradle.kts`.
Keep Google and Maven Central enabled.

```kotlin
maven {
    url = rootProject.file("inttegro-maven").toURI()
    content { includeGroup("com.inttegro") }
}
```

## Present checkout

```dart
import 'package:inttegro_flutter/events.dart';
import 'package:inttegro_flutter/payment_sheet.dart';

// Your backend must create and finalize the Order before this handoff.
final checkout = await merchantBackend.createCheckoutOrder(cart);
final orderId = checkout.orderId;

final lifecycleSubscription = Inttegro.instance.paymentSheetEvents.listen(
  (event) {
    switch (event.type) {
      case PaymentSheetEventType.presented:
        onPaymentFlowStarted();
      case PaymentSheetEventType.paymentAttemptStarted:
        onPaymentAttemptStarted();
      case PaymentSheetEventType.paymentAttemptFailed:
        // Recoverable: the customer can retry without leaving the native sheet.
        onPaymentAttemptFailed(
          order: event.order!,
          failure: event.failure!,
        );
      case PaymentSheetEventType.paymentActionRequired:
        onPaymentActionRequired(
          order: event.order!,
          action: event.action!,
        );
      default:
        break;
    }
  },
);

await Inttegro.instance.initializePaymentSheet(
  PaymentSheetConfiguration(
    orderId: orderId,
    title: 'Complete contribution',
    returnUrl: Uri.parse('merchant-app://inttegro-return'),
    appearance: const PaymentSheetAppearance(
      theme: PaymentSheetTheme.system,
    ),
    telemetry: activeTraceContext, // Optional traceparent and tracestate.
    features: const PaymentSheetFeatures(
      showLineItems: true,
      showInvoiceDownload: true,
      showReceiptDownload: true,
      allowPaymentMethodChange: false,
    ),
  ),
);

try {
  final result = await Inttegro.instance.presentPaymentSheet();

  switch (result) {
    case PaymentSheetCompleted(:final order):
      onPaymentCompleted(order: order);
      await merchantBackend.verifyOrderPayment(order.id);
    case PaymentSheetCanceled(:final order):
      onPaymentCanceled();
      if (order != null) preserveCheckoutContext(order.id);
    case PaymentSheetFailed(:final failure):
      onPaymentSheetFailed(
        code: failure.code,
        message: failure.message,
      );
  }
} finally {
  await lifecycleSubscription.cancel();
}
```

For a Buy link, initialize with the client-safe Purchase Intent instead of a
finalized Order:

```dart
await Inttegro.instance.initializePaymentSheet(
  PaymentSheetConfiguration(purchaseIntentId: buyLink.purchaseIntentId),
);
```

The native sheet retrieves the Buy-link choices and lets the payer choose the
product variant, quantity, customer details, and—when supported—amount. It
prepares the Order on Continue to resolve available payment methods. The
payer then chooses a method and authorizes payment. Supply
exactly one of `orderId` or `purchaseIntentId`.

The umbrella `inttegro_flutter.dart` library remains supported. Applications
that prefer responsibility-based API pages can use focused libraries:

```dart
import 'package:inttegro_flutter/payment_sheet.dart';
import 'package:inttegro_flutter/events.dart';
import 'package:inttegro_flutter/telemetry.dart';
```

These are libraries in one pub package, not separate native implementations.
They stay on one version and delegate to the same iOS or Android state machine.

All feature flags are optional. Line items and post-payment downloads are off
by default; changing an attached payment method remains allowed by default.
When line items are enabled, the Order summary still starts collapsed. Opening
it expands the native sheet as the items are revealed.
Invoice and receipt actions appear only when Checkout returns the corresponding
document link after payment succeeds. Disabling payment-method changes does not
block collection when the Order has no attached method.

Finalizing an Order seals its amount and activates checkout; it does not mean
the payment has completed. Treat `PaymentSheetCompleted` as immediate client UI
state. Verify the owner-scoped Order from your backend before fulfillment.

The method channel maps directly to the shared native iOS and Android payment
artifacts. Those native implementations own presentation, accessibility,
authentication, payment collection, and lifecycle state; Dart only validates
the public input and decodes the result.

`paymentSheetEvents` provides typed application-facing lifecycle events. A
failed attempt is recoverable and does not resolve the presentation; the
terminal `PaymentSheetResult` drives completion, cancellation, and sheet-failure
behavior.

Use `paymentSheetTelemetryEvents` separately for ordered Checkout network
diagnostics. Inttegro does not install or own an exporter: the host decides
whether to translate them into spans, logs, or other signals. Events contain
bounded status and correlation metadata, never Order or Payment IDs, customer
or payer data, payment-method details, request or response bodies, redirect
URLs, or raw error messages. `flowId` and `requestId` should not be used as
metric labels. Subscribe before presenting the sheet so the first event is not
missed.

If Checkout returns `503` with a valid `Retry-After` delay, the native SDK
retries an idempotent payment request or a credentials read once. Retrying
a read never resubmits the payment. Transport-only request identifiers
and retry timing remain in `paymentSheetTelemetryEvents`; public lifecycle
failures carry only a stable code, safe message, and recoverability flag.

The package registers an Android and iOS plugin for each Flutter engine. The
plugins keep presentation state isolated per engine and delegate to the same
native `Inttegro` artifacts used by the React Native SDK. CocoaPods links the
iOS artifact through `inttegro_flutter.podspec`, while Gradle resolves
`com.inttegro:inttegro-android:0.5.1`.

## Native payment sheet preview

The iOS test payment shows card entry and a 3D Secure challenge for a direct
merchant. The Android example shows a completed Merchant of Record test payment.

<table>
  <tr>
    <td><img src="https://studio.inttegro.dev/img/sdk/mobile/payment-sheet-ios-card.png" alt="iOS card entry for a €12.50 direct payment" width="220"></td>
    <td><img src="https://studio.inttegro.dev/img/sdk/mobile/payment-sheet-ios-3ds.png" alt="iOS 3D Secure test challenge asking for a one-time code" width="220"></td>
    <td><img src="https://studio.inttegro.dev/img/sdk/mobile/payment-sheet-android-paid.png" alt="The Android sheet confirms payment of EUR 12.50 to Inttegro MoR" width="220"></td>
  </tr>
</table>

See [the chooser and Mobile Money quote](https://studio.inttegro.dev/mobile#how-customers-choose-a-payment-method)
and the [platform galleries](https://studio.inttegro.dev/mobile/flutter#native-payment-sheet).

## Native checkout setup

Rebuild the host app after installing the SDK. The native payment sheet
handles payment details and authentication for both direct and Merchant of
Record payments.

- **iOS** — Register the URL scheme `inttegro-<lowercase-bundle-id>` in URL Types.
  The plugin forwards app delegate returns automatically. If your app handles scene URLs directly, pass them to `InttegroPaymentSheetCoordinator.handleStripeReturn(_:)` from the Inttegro iOS library.
  For Apple Pay, enable the capability, configure the merchant ID with Stripe
  and set `InttegroApplePayMerchantID` and `InttegroMerchantCountryCode` in
  `Info.plist`.
- **Android** — For Google Pay, set the application metadata
  `com.inttegro.payments.MERCHANT_COUNTRY_CODE` in AndroidManifest.xml.
  Both wallets use the merchant’s two-letter uppercase country code.
  Wallet visibility also depends on the device and the Order.

## Requirements

- Flutter 3.44 or later and Dart 3.12 or later
- iOS 16 or later
- Android API 26 or later

Add the package, fetch dependencies, and rebuild the application so Flutter can
register the native plugin. Hot reload alone cannot add a newly installed
native plugin to a running application.
