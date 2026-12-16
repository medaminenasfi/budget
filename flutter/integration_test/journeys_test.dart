// Runs the QA user journeys on a real device or emulator:
//   flutter test integration_test/journeys_test.dart -d <device>
// Each journey uses isolated in-memory databases; no app data is touched.
import 'package:integration_test/integration_test.dart';

import '../test/qa_journeys_test.dart' as journeys;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  journeys.main();
}
