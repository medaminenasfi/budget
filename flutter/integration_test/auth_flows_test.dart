// Runs the authentication flows (sign-up, login, PIN lock, sign-out) on a
// real device or emulator:
//   flutter test integration_test/auth_flows_test.dart -d <device>
// Uses an in-memory database and mocked secure storage; no app data is
// touched.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/auth_test.dart' as auth;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Typed text goes through the simulated keyboard: the real one would race
  // with it. The soft keyboard itself is checked by the screenshot tour.
  setUp(binding.testTextInput.register);
  auth.main();
}
