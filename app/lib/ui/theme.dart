import 'package:flutter/material.dart';

/// Identitas visual mengikuti nuansa materi publik kegiatan (kuning cerah + hitam arang).
/// Hanya warna dan gaya: tidak ada logo PVMBG/ESDM/Badan Geologi (aturan panitia).
const Color kYellow = Color(0xFFFFE600);
const Color kInk = Color(0xFF1B1B1B);
const Color kPaper = Color(0xFFF6F5EF);
const Color kLine = Color(0xFFE2E0D3);
const Color kMuted = Color(0xFF5A5850);
const Color kAlert = Color(0xFFD9481C);

/// Gaya judul tebal miring seperti materi kegiatan.
TextStyle displayStyle(double size, {Color color = kInk}) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      letterSpacing: 0.6,
      height: 1.1,
      color: color,
    );

ThemeData buildTheme() {
  const scheme = ColorScheme.light(
    primary: kInk,
    onPrimary: Colors.white,
    primaryContainer: kYellow,
    onPrimaryContainer: kInk,
    secondary: kYellow,
    onSecondary: kInk,
    secondaryContainer: Color(0xFFFFF4A8),
    onSecondaryContainer: kInk,
    tertiaryContainer: Color(0xFFE9E7DB),
    onTertiaryContainer: kInk,
    error: kAlert,
    errorContainer: Color(0xFFFFDAD2),
    onErrorContainer: Color(0xFF5C1300),
    surface: kPaper,
    onSurface: kInk,
    onSurfaceVariant: kMuted,
    surfaceContainerHighest: Color(0xFFECEADF),
    outline: Color(0xFF8A877A),
    outlineVariant: kLine,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final t = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: kPaper,
    textTheme: t.copyWith(
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.2),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      labelSmall: t.labelSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.0),
      bodyMedium: t.bodyMedium?.copyWith(height: 1.45),
      bodySmall: t.bodySmall?.copyWith(height: 1.4),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kLine),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kYellow,
        foregroundColor: kInk,
        shape: const StadiumBorder(),
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kInk,
        side: const BorderSide(color: kInk, width: 1.5),
        shape: const StadiumBorder(),
        minimumSize: const Size(48, 48),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
  );
}
