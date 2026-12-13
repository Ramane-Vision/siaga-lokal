import 'package:flutter/material.dart';

/// Identitas visual: putih bersih, hitam tinta, garis tipis 1 px, tipografi tebal dengan jarak huruf
/// rapat untuk judul (mengikuti ref/WEB-DESIGN.pdf). Warna hanya jadi aksen kecil.
/// Hanya warna dan gaya: tidak ada logo PVMBG/ESDM/Badan Geologi (aturan panitia).
const Color kInk = Color(0xFF141413);
const Color kMuted = Color(0xFF575653); // >6:1 di atas putih dan kanvas
const Color kLine = Color(0xFFD6D4CC);
const Color kCanvas = Color(0xFFE7E5DE); // latar layar, kartu putih di atasnya
const Color kSoft = Color(0xFFF0F0EC);
const Color kBlue = Color(0xFF1760C4); // tautan
const Color kTeal = Color(0xFF0F766E); // label kecil di atas judul
const Color kAlert = Color(0xFFC2410C); // khusus penanda zona
const Color kPaper = Colors.white;

/// Warna baku status gunung api, urut Level I sampai IV.
const List<Color> kLevelColors = [Color(0xFF2E8B57), Color(0xFFE0A800), Color(0xFFE0651A), Color(0xFFC62828)];
const Color kDeep = Color(0xFF0D2B2E); // kepala layar
const Color kDeepTeal = Color(0xFF12504B);

/// Lebar mulai tata letak desktop, dan lebar maksimum isi.
const double kWide = 900;
const double kMaxContent = 1120;

const String kFont = 'Inter';

/// Font judul (Plus Jakarta Sans, OFL 1.1). Isi tetap Inter.
const String kDisplayFont = 'PlusJakartaSans';

/// Judul besar: tebal, jarak huruf -5% ukuran, baris rapat.
TextStyle headlineStyle(double size, {Color color = kInk}) {
  // Ukuran besar diperkecil sedikit supaya judul tidak mendominasi layar ponsel.
  final s = size > 24 ? size * 0.8 : size;
  return TextStyle(
    fontFamily: kDisplayFont,
    fontSize: s,
    fontWeight: FontWeight.w700,
    fontVariations: const [FontVariation('wght', 760)],
    letterSpacing: -s * 0.03,
    height: 1.15,
    color: color,
  );
}

/// Angka dan koordinat berlebar seragam agar sejajar seperti instrumen.
const List<FontFeature> kTabular = [FontFeature.tabularFigures()];

/// Judul kartu/sel: regular-medium, rapat.
TextStyle titleStyle(double size, {Color color = kInk, FontWeight weight = FontWeight.w500}) => TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: -size * 0.025,
      height: 1.18,
      color: color,
    );

/// Label kecil huruf kapital berjarak lebar. Pemanggil yang memanggil `.toUpperCase()`.
TextStyle eyebrowStyle({Color color = kInk, FontWeight weight = FontWeight.w700, double size = 11}) => TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: size * 0.18,
      height: 1.3,
      color: color,
    );

/// Margin samping isi: lebih lega di layar lebar.
double gutterFor(double width) => width >= kWide ? 36 : 20;

ThemeData buildTheme() {
  const scheme = ColorScheme.light(
    primary: kInk,
    onPrimary: Colors.white,
    secondary: kBlue,
    onSecondary: Colors.white,
    surface: Colors.white,
    onSurface: kInk,
    onSurfaceVariant: kMuted,
    surfaceContainerHighest: kSoft,
    outline: Color(0xFFB9B9BF),
    outlineVariant: kLine,
    error: kAlert,
    onError: Colors.white,
    errorContainer: Color(0xFFFFF1EA),
    onErrorContainer: Color(0xFF7A2606),
    tertiaryContainer: kSoft,
    onTertiaryContainer: kInk,
    secondaryContainer: kSoft,
    onSecondaryContainer: kInk,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: kFont);
  final t = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: kCanvas,
    textTheme: t.copyWith(
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.5),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelSmall: t.labelSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.6),
      bodyMedium: t.bodyMedium?.copyWith(height: 1.55),
      bodySmall: t.bodySmall?.copyWith(height: 1.5),
    ),
    dividerTheme: const DividerThemeData(color: kLine, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: kInk, linearTrackColor: kLine),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kInk,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        textStyle: const TextStyle(fontFamily: kFont, fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kInk,
        side: const BorderSide(color: Color(0xFFD4D4D8)),
        shape: const StadiumBorder(),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: const TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kBlue,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: kInk, minimumSize: const Size(48, 48)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: kInk,
      contentTextStyle: TextStyle(fontFamily: kFont, color: Colors.white, fontSize: 14),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
