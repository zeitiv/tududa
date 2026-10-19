import 'package:material_ui/material_ui.dart';

import 'gen/app_localizations.dart';

/// App strings plus the Material, Cupertino and Widgets localizations from
/// `material_ui`. The generated [AppLocalizations.localizationsDelegates]
/// still points at the legacy `flutter_localizations` delegates, whose
/// `MaterialLocalizations` type `material_ui` widgets don't read.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
