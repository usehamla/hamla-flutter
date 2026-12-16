## 0.1.1

- Android: pushes keep their picture and buttons while the app is in the background. Hamla now sends them as data only and the SDK draws them (Android SDK 0.1.1).
- Apps with their own `FirebaseMessagingService` call `Hamla.handleMessage(this, message)`, passing the service.
- `Hamla.setPushEnabled(false)` turns Hamla's pushes off on this phone (your app's own setting); `Hamla.pushEnabled()` reads it.
- Android: tapping a push's button also takes the push away, as a tap on its body does.
- A phone registers again after an SDK update, so Hamla knows which version it can send to.
- When pushes are turned off (notifications, Hamla's Android channel, or the switch), Hamla hears why at once: on Android even when a push arrives before the app is opened again.

## 0.1.0

- First release, over Hamla's native iOS and Android SDKs.
- Push from Hamla's campaigns, with pictures and buttons. A tap always opens the app and is counted.
- Links: a tapped link opens the app's own screen, or `Hamla.setLinkHandler`; a web link opens in an in-app browser, never the browser app.
- Screens: `Hamla.observer` reports every named route; `Hamla.screen(name, link:)` adds the deep link a push can open.
- People: `Hamla.identify`, and `Hamla.installId()` for your server to vouch for who is signed in, so personal pushes reach only that person's phone.
- Events with `Hamla.track`, `Hamla.reset` on sign-out, and `Hamla.doctor()` to check the setup.
