// Host side of the screenshot tour: saves each screenshot the device takes.
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/screenshot_tour_test.dart \
//     --dart-define=QA_SIZE=390x844 -d <device>
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        // "390x844__home" → reports/screenshots/390x844/home.png
        final file = File('reports/screenshots/${name.replaceAll('__', '/')}.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes);
        return true;
      },
    );
