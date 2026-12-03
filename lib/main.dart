import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_feed_screen.dart';

class ThemeController {
  static const String _themeKey = 'entrypath_theme_mode';
  static final ValueNotifier<ThemeMode> mode =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    switch (prefs.getString(_themeKey)) {
      case 'light':
        mode.value = ThemeMode.light;
        break;
      case 'dark':
        mode.value = ThemeMode.dark;
        break;
      default:
        mode.value = ThemeMode.system;
    }
  }

  static Future<void> toggle(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final next = isDark ? ThemeMode.light : ThemeMode.dark;
    mode.value = next;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _themeKey,
      next == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeController.loadSaved();
  runApp(const RemoteJobsApp());
}

class RemoteJobsApp extends StatelessWidget {
  const RemoteJobsApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryTeal = Color(0xFF0F4C5C);
    const secondaryAmber = Color(0xFFB45309);
    const lightBg = Color(0xFFF8FAFC);
    const lightSurface = Color(0xFFFFFFFF);
    const lightBorder = Color(0xFFE2E8F0);
    const lightText = Color(0xFF0F172A);
    const lightMuted = Color(0xFF475569);

    const darkPrimaryTeal = Color(0xFF2DD4BF);
    const darkSecondaryAmber = Color(0xFFFBBF24);
    const darkBg = Color(0xFF0B1120);
    const darkSurface = Color(0xFF111827);
    const darkBorder = Color(0xFF1E293B);
    const darkText = Color(0xFFF1F5F9);
    const darkMuted = Color(0xFF94A3B8);

    final lightScheme = const ColorScheme.light(
      primary: primaryTeal,
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFE0F2FE),
      onPrimaryContainer: Color(0xFF082F49),
      secondary: secondaryAmber,
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFFEF3C7),
      onSecondaryContainer: Color(0xFF78350F),
      surface: lightSurface,
      onSurface: lightText,
      onSurfaceVariant: lightMuted,
      surfaceContainerHighest: Color(0xFFF1F5F9),
      outlineVariant: lightBorder,
    );

    final darkScheme = const ColorScheme.dark(
      primary: darkPrimaryTeal,
      onPrimary: Color(0xFF042F2E),
      primaryContainer: Color(0xFF134E4A),
      onPrimaryContainer: Color(0xFFCCFBF1),
      secondary: darkSecondaryAmber,
      onSecondary: Color(0xFF451A03),
      secondaryContainer: Color(0xFF78350F),
      onSecondaryContainer: Color(0xFFFEF3C7),
      surface: darkSurface,
      onSurface: darkText,
      onSurfaceVariant: darkMuted,
      surfaceContainerHighest: Color(0xFF1E293B),
      outlineVariant: darkBorder,
    );

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, currentMode, _) {
        return MaterialApp(
          title: 'EntryPath Remote Jobs',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: lightScheme,
            scaffoldBackgroundColor: lightBg,
            appBarTheme: const AppBarTheme(
              backgroundColor: lightBg,
              foregroundColor: lightText,
              elevation: 0,
              scrolledUnderElevation: 1,
              centerTitle: false,
              titleTextStyle: TextStyle(
                color: lightText,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            cardTheme: CardThemeData(
              color: lightSurface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: lightBorder),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: lightSurface,
              hintStyle: const TextStyle(color: lightMuted, fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: lightBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: lightBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primaryTeal, width: 1.5),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: darkScheme,
            scaffoldBackgroundColor: darkBg,
            appBarTheme: const AppBarTheme(
              backgroundColor: darkBg,
              foregroundColor: darkText,
              elevation: 0,
              scrolledUnderElevation: 1,
              centerTitle: false,
              titleTextStyle: TextStyle(
                color: darkText,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            cardTheme: CardThemeData(
              color: darkSurface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: darkBorder),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: darkSurface,
              hintStyle: const TextStyle(color: darkMuted, fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: darkBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: darkBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: darkPrimaryTeal, width: 1.5),
              ),
            ),
          ),
          home: const HomeFeedScreen(),
        );
      },
    );
  }
}
