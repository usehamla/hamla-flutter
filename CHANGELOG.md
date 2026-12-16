## 0.2.1

- Push after a reinstall or a new phone: Android and iOS restore an app's saved settings from a backup, and the SDK's came back with the old install's id, push token and registration, so the new install could believe it was already registered and share an id with the old phone. The SDK now keeps a marker where backups never reach; saved state without it starts fresh (new install id, registers its own token, joins message updates again). The app's switch for Hamla's pushes is kept.

## 0.2.0

- In-app messages: Hamla's campaigns can show a message inside the app, on top of a screen (a sheet, a banner or a card) or in a place you add once with `HamlaSlot('home_top')`. Each message is checked by Hamla before it shows, runs in a sealed web view, wears your app's look (`Hamla.setMessageTheme`), and can open one of your screens or ask for push.
- Views, taps, closes and what a message tracks are reported on its campaign.
- A message the business approves shows while the app is open: Hamla sends a silent "check now" ping (Android: a Firebase topic the SDK joins, no notification permission needed; iOS: a background push to phones that allowed push, with Background Modes → Remote notifications). Phones also check again on every screen change and every return to the app.
- A link in a message that points at one of your screens (a deep link) opens that screen and counts as a tap.

## 0.1.1

- Android: pushes keep their picture and buttons while the app is in the background. Hamla now sends them as data only and the SDK draws them (Android SDK 0.1.1).
- Apps with their own `FirebaseMessagingService` call `Hamla.handleMessage(this, message)`, passing the service.
- `Hamla.setPushEnabled(false)` turns Hamla's pushes off on this phone (your app's own setting); `Hamla.pushEnabled()` reads it.
- Android: tapping a push's button also takes the push away, as a tap on its body does.
- A phone registers again after an SDK update, so Hamla knows which version it can send to.
- When pushes are turned off (notifications, Hamla's Android channel, or the switch), Hamla hears why at once: on Android even when a push arrives before the app is opened again.
- Nothing is lost on a bad network: events wait through a Hamla outage or a rate limit (5xx, 408, 429) instead of being dropped, `identify` and `reset` wait too, and all of it is sent when the app comes back to the front.
- An event stays with the person who was signed in when it happened, also when it is sent after `reset`.
- Android: two pushes from one campaign each open their own link (both opened the newer one).
- iOS: a number 1 or 0 from Dart is sent as a number, not true/false; a NaN or infinite property no longer crashes the app; calls on the main thread never wait behind a slow request.
- Blank `userId`, `email` or `phone` are left out of `identify` instead of being sent empty.
- `Hamla.observer` never breaks navigation, even when `linkFor` throws or returns a link that is too long.
- The Android plugin builds in apps on Android Gradle plugin 8 (it failed with "Unresolved reference: kotlin").

## 0.1.0

- First release, over Hamla's native iOS and Android SDKs.
- Push from Hamla's campaigns, with pictures and buttons. A tap always opens the app and is counted.
- Links: a tapped link opens the app's own screen, or `Hamla.setLinkHandler`; a web link opens in an in-app browser, never the browser app.
- Screens: `Hamla.observer` reports every named route; `Hamla.screen(name, link:)` adds the deep link a push can open.
- People: `Hamla.identify`, and `Hamla.installId()` for your server to vouch for who is signed in, so personal pushes reach only that person's phone.
- Events with `Hamla.track`, `Hamla.reset` on sign-out, and `Hamla.doctor()` to check the setup.
