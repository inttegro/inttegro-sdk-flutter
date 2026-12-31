# Changelog

## 0.6.1 - 2026-12-31

- Resolve the active iOS screen when presenting checkout, including when Flutter attaches it after plugin registration.
- Use native iOS and Android 0.5.1. The Android sheet now supplies its own Material theme for card entry.
- Accept `checkout.payment_credentials` diagnostic events and keep support for earlier native events.

## 0.6.0 - 2026-12-28

- Use the iOS and Android 0.5.0 payment sheets.
- Show the device wallet, preferred and local methods, then **More payment methods**.
- Review foreign-currency Mobile Money payments in GHS inside the sheet.
- Collect cards in the Inttegro sheet and support native payment forms and wallets for direct and MoR merchants.
- Verify payment with Checkout after authentication. See the README for app return and wallet setup.
- Prepare the Order on Continue for Buy links so the payer sees eligible methods.
- Report the selected method type in payment sheet change events.

## 0.5.2 - 2026-10-17

- Add configurable payment-sheet titles.
- Support light, dark, and system appearance modes through the native bridge.
- Update the native iOS and Android dependency to 0.4.3.

## 0.5.1 - 2026-10-17

- Support fixed-price, customer-selected, and variant Buy links without
  creating an Order until the payer presses Pay in the native sheet.
- Update the native iOS and Android dependency to 0.4.2.

## 0.5.0 - 2026-10-16

- Align the Flutter bridge with the canonical web and native Checkout
  lifecycle, including flow IDs and monotonic event sequences.
- Return the exact terminal lifecycle event from `presentPaymentSheet()` and
  include the client-safe Order snapshot when Checkout completes.
- Add payment-action, processing, recoverable-attempt-failure, cancellation,
  and terminal-failure events with sanitized payloads.
- Update the native iOS and Android dependency to 0.4.0.

## 0.4.0 - 2026-10-03

- Honor server-directed retry delays for transient Checkout mutations.
- Expose request IDs and retry delays in failure results and telemetry.
- Support customer-selected amounts for Purchase Intents and editable line items
  in mixed-price Orders.
- Update the native iOS and Android dependency to 0.3.0.

## 0.3.0 - 2026-09-10

- Add the initial Flutter facade for the native Inttegro payment sheet.
