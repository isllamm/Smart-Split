import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  await integrationDriver(
    onScreenshot: (screenshotName, screenshotBytes, [args]) async {
      Directory('docs/screenshots').createSync(recursive: true);
      final outPath = 'docs/screenshots/$screenshotName.png';
      await File(outPath).writeAsBytes(screenshotBytes);
      return true;
    },
  );
}
