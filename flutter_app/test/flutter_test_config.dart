// Runs before every test file. Tests have no internet, so Google Fonts must not
// try to download Poppins; the default test font is used instead.
import 'dart:async';

import 'package:google_fonts/google_fonts.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  await testMain();
}
