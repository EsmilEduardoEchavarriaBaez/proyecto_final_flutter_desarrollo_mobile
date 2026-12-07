import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'app_localizations_es.dart';

export 'app_localizations.dart';

/// Acceso corto a los textos localizados, con respaldo en español para pruebas
/// de widgets aislados sin `localizationsDelegates`.
extension AppL10nContext on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEs();
}
