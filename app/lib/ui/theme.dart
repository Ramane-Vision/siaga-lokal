import 'package:flutter/material.dart';

/// Gaya editorial: kertas krem hangat, tinta hitam, garis 1 px, kuning sebagai aksen kecil, biru untuk tautan.
/// Kontras teks kecil diperiksa >= 4,5:1 terhadap kertas (kPaper) dan kSoft. Tanpa logo PVMBG/ESDM/Badan Geologi.
const Color kInk = Color(0xFF1B1B1B);
const Color kPaper = Color(0xFFF6F5EF);
const Color kMuted = Color(0xFF5A5850);
const Color kLine = Color(0xFFE2E0D3);
const Color kBlue = Color(0xFF1B6FD1);
/// Aksen kuning dipakai sebagai isian kecil (penanda, pilihan aktif, lencana); teks di atasnya selalu kInk.
const Color kYellow = Color(0xFFFFE600);
const Color kAlert = Color(0xFFBF3A10);
const Color kSoft = Color(0xFFE9E7DB);

const String kFont = 'Inter';

/// Judul besar: tebal, jarak huruf sangat rapat.
TextStyle headlineStyle(double size, {Color color = kInk}) => TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: -size * 0.05,
      height: 0.98,
      color: color,
    );

/// Label kecil kapital berjarak lebar.
TextStyle eyebrowStyle({Color color = kMuted}) => TextStyle(
      fontFamily: kFont,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.6,
      height: 1.4,
      color: color,
    );

/// Tautan aksi: biru, kapital, berpanah.
TextStyle linkStyle() => const TextStyle(
      fontFamily: kFont,
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.4,
      color: kBlue,
    );

ThemeData buildTheme() {
  const scheme = ColorScheme.light(
    primary: kInk,
    onPrimary: Colors.white,
    primaryContainer: kSoft,
    onPrimaryContainer: kInk,
    secondary: kYellow,
    onSecondary: kInk,
    secondaryContainer: kSoft,
    onSecondaryContainer: kInk,
    tertiaryContainer: kSoft,
    onTertiaryContainer: kInk,
    error: kAlert,
    errorContainer: Color(0xFFFBE9E3),
    onErrorContainer: Color(0xFF5C1300),
    surface: kPaper,
    onSurface: kInk,
    onSurfaceVariant: kMuted,
    surfaceContainerHighest: kSoft,
    outline: Color(0xFF8D9097),
    outlineVariant: kLine,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: kFont);
  final t = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: kPaper,
    textTheme: t.copyWith(
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.5),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: t.bodyMedium?.copyWith(height: 1.55),
      bodySmall: t.bodySmall?.copyWith(height: 1.5),
    ),
    dividerTheme: const DividerThemeData(color: kLine, thickness: 1, space: 1),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: kPaper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28), side: const BorderSide(color: kLine)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kInk,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        textStyle: const TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kInk,
        side: const BorderSide(color: kLine, width: 1.5),
        shape: const StadiumBorder(),
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: kPaper,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
  );
}
