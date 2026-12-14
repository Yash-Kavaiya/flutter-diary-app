import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  runApp(const ProviderScope(child: DiaryApp()));
}

/// The bundled fonts' OFL texts, shown on the licences page.
Stream<LicenseEntry> _fontLicenses() async* {
  for (final family in ['Fraunces', 'GoogleSans']) {
    final text = await rootBundle.loadString('assets/fonts/OFL-$family.txt');
    yield LicenseEntryWithLineBreaks([family], text);
  }
}
