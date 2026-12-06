/// The resolved UI language for the R9 presentation layer.
///
/// The app already resolves a [Locale] through `localeProvider` and
/// `MaterialApp`. R9's date vocabulary and string table are plain Dart, so they
/// read the resolved language from here instead of threading a context through
/// every helper. `R9AppShell` refreshes it on each build, which is exactly when
/// `Localizations.localeOf(context)` can have changed.
class R9Locale {
  R9Locale._();

  static String code = 'zh';

  static bool get isZh => code.toLowerCase().startsWith('zh');
}
