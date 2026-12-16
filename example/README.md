# hamla_flutter example

A small shop app that uses Hamla's SDK: screens, a saved-item event, and
in-app messages on top of a screen and in `HamlaSlot('home_top')`.

```bash
flutter create --platforms ios,android --org io.hamla .   # once: the platform folders
flutter run --dart-define=HAMLA_BUSINESS=<businessId> --dart-define=HAMLA_API=https://app.hamla.io
```

## Try it with no account

`tool/test_server.mjs` stands in for Hamla: it answers with four recorded
messages (a sheet, a band in `home_top`, a one-question card, and a push ask
after you save an item) and prints every view, tap and close the app reports.

```bash
pnpm --filter @hamla/shared build && pnpm --filter @gethamla/sdk build   # from the repo root, once
node tool/test_server.mjs
flutter run   # iOS simulator; Android emulator: --dart-define=HAMLA_API=http://10.0.2.2:4545
```

The iOS simulator needs `NSAppTransportSecurity` → `NSAllowsLocalNetworking`
and `NSAllowsArbitraryLoadsInWebContent` in `ios/Runner/Info.plist` to reach
the plain-http test server. A real Hamla server is https and needs neither.
