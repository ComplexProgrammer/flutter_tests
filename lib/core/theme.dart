import 'package:material_ui/material_ui.dart';

// Metro belgisi: tun köki, chiroq sariği va platforma chizigʻi.
const kNight = Color(0xFF10264D);
const kNight2 = Color(0xFF1D3A6E);
const kWindowOff = Color(0xFF48618E);
const kLine = Color(0xFF2A66D9);
const kLamp = Color(0xFFFFC93C);
const kInk = Color(0xFF14223B);
const kOnNight = Color(0xFFC9D6EC);

const kSuccessColor = Color(0xFF157A4A);
const kErrorColor = Color(0xFFC93A2B);
const kWarningColor = Color(0xFFB97A00);

const kContentWidth = 720.0;

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: kLine,
    brightness: brightness,
    primary: dark ? const Color(0xFF8DB2F7) : kLine,
    onPrimary: dark ? const Color(0xFF0B1A38) : Colors.white,
    secondary: kLamp,
    onSecondary: kInk,
    // Tanlangan filtr va segment: chiroq rangining och tusi
    secondaryContainer: dark
        ? const Color(0xFF5A4A1C)
        : const Color(0xFFFFE7A8),
    onSecondaryContainer: dark ? const Color(0xFFFFE7A8) : kInk,
    surface: dark ? const Color(0xFF0C1730) : Colors.white,
    onSurface: dark ? const Color(0xFFE8EEF8) : kInk,
    onSurfaceVariant: dark ? const Color(0xFFABBAD4) : const Color(0xFF4C5E7A),
    outlineVariant: dark ? const Color(0xFF2C4270) : const Color(0xFFD3DDEA),
    outline: dark ? const Color(0xFF5B73A3) : const Color(0xFF8FA2BF),
    surfaceContainerLow: dark
        ? const Color(0xFF14244A)
        : const Color(0xFFF3F6FB),
    surfaceContainer: dark ? const Color(0xFF14244A) : const Color(0xFFE9EFF7),
    surfaceContainerHigh: dark
        ? const Color(0xFF1A2E5B)
        : const Color(0xFFE9EFF7),
    surfaceContainerHighest: dark
        ? const Color(0xFF22386A)
        : const Color(0xFFDDE6F2),
    error: dark ? const Color(0xFFF08C7F) : kErrorColor,
  );
  final radius = BorderRadius.circular(14);
  const button = TextStyle(
    fontFamily: 'Overpass',
    fontSize: 17,
    fontWeight: FontWeight.w700,
  );
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Overpass',
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: dark ? const Color(0xFF14244A) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 54),
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: button,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: kLamp,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? kInk
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surfaceContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide.none,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: scheme.surface,
      constraints: const BoxConstraints(maxWidth: kContentWidth),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: scheme.surface),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1.5,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

extension ThemeX on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get mutedText => colors.onSurfaceVariant;

  /// Togʻri/xato ranglari tungi fonda ham oʻqiladigan boʻlishi kerak.
  Color get right => isDark ? const Color(0xFF6FD3A0) : kSuccessColor;
  Color get wrong => isDark ? const Color(0xFFF08C7F) : kErrorColor;
  Color get warn => isDark ? kLamp : kWarningColor;
}

/// Har fan — metroning bitta yoʻli: oʻz rangi va belgisi bor.
class Subject {
  final Color color;
  final IconData icon;
  const Subject(this.color, this.icon);

  static const _all = {
    'matematika': Subject(Color(0xFF2A66D9), Icons.calculate_rounded),
    'algebra': Subject(Color(0xFF3D4FC4), Icons.functions_rounded),
    'geometriya': Subject(Color(0xFF3D4FC4), Icons.square_foot_rounded),
    'ona tili': Subject(Color(0xFF0B7F86), Icons.edit_note_rounded),
    'adabiyot': Subject(Color(0xFFB03A6B), Icons.auto_stories_rounded),
    'ingliz tili': Subject(Color(0xFF7447C4), Icons.translate_rounded),
    'geografiya': Subject(Color(0xFF2F7D3B), Icons.public_rounded),
    'biologiya': Subject(Color(0xFF5B7F16), Icons.eco_rounded),
    'kimyo': Subject(Color(0xFFC2560C), Icons.science_rounded),
    'fizika': Subject(Color(0xFFC2560C), Icons.bolt_rounded),
    'jahon tarixi': Subject(Color(0xFF8A5A1E), Icons.travel_explore_rounded),
    'informatika': Subject(Color(0xFF44546E), Icons.computer_rounded),
  };

  /// [name] — fanning oʻzbekcha nomi.
  static Subject of(String name) {
    final key = name.trim().toLowerCase();
    if (key.endsWith('zbekiston tarixi')) {
      return const Subject(Color(0xFFA4402A), Icons.account_balance_rounded);
    }
    return _all[key] ?? const Subject(kLine, Icons.menu_book_rounded);
  }
}
