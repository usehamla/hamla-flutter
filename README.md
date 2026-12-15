# hamla_flutter

Push from [Hamla](https://hamla.io)'s campaigns to your Flutter app, plus
identify and events. A thin layer over Hamla's native iOS and Android SDKs.

```dart
import 'package:hamla_flutter/hamla_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Hamla.start('<businessId>');
  runApp(const MyApp());
}

await Hamla.identify(userId: user.id, email: user.email); // after sign-in
await Hamla.requestPushPermission();                     // when the person sees why
await Hamla.track('booked', {'service': 'Haircut'});
print(await Hamla.doctor());                             // what is missing, and the fix
```

The full setup, including Firebase on Android, the Push capability and the
Notification Service Extension on iOS, and saving the app's push key in Hamla,
is in [AGENTS.md](https://github.com/usehamla/hamla-flutter/blob/main/AGENTS.md).
It is written so a coding agent can follow it.
