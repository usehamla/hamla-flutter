## 0.1.0

- First release, over Hamla's native iOS and Android SDKs.
- Push from Hamla's campaigns, with pictures and buttons. A tap always opens the app and is counted.
- Links: a tapped link opens the app's own screen, or `Hamla.setLinkHandler`; a web link opens in an in-app browser, never the browser app.
- Screens: `Hamla.observer` reports every named route; `Hamla.screen(name, link:)` adds the deep link a push can open.
- People: `Hamla.identify`, and `Hamla.installId()` for your server to vouch for who is signed in, so personal pushes reach only that person's phone.
- Events with `Hamla.track`, `Hamla.reset` on sign-out, and `Hamla.doctor()` to check the setup.
