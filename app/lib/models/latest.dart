import 'envelope.dart';

/// Kejadian terbaru dari `/api/latest` (bentuk proyeksi backend). Teks ditampilkan apa adanya.
class QuakeEvent {
  const QuakeEvent({
    this.judul,
    this.magnitude,
    this.kedalamanKm,
    this.lokasi,
    this.waktuLokal,
    this.zonaWaktu,
    this.berpotensiTsunami,
    this.rekomendasi,
    this.tautan,
  });

  final String? judul;
  final num? magnitude;
  final num? kedalamanKm;
  final String? lokasi;
  final String? waktuLokal;
  final String? zonaWaktu;
  final bool? berpotensiTsunami;
  final String? rekomendasi;
  final String? tautan;

  factory QuakeEvent.fromJson(Map<String, dynamic> j) => QuakeEvent(
        judul: j['judul'] as String?,
        magnitude: j['magnitude'] as num?,
        kedalamanKm: j['kedalaman_km'] as num?,
        lokasi: j['lokasi'] as String?,
        waktuLokal: j['waktu_lokal'] as String?,
        zonaWaktu: j['zona_waktu'] as String?,
        berpotensiTsunami: j['berpotensi_tsunami'] as bool?,
        rekomendasi: j['rekomendasi'] as String?,
        tautan: j['tautan'] as String?,
      );
}

class LandslideReport {
  const LandslideReport({this.judul, this.waktuLokal, this.zonaWaktu, this.pelapor, this.kutipan, this.kutipanTerpotong = false, this.tautan});

  final String? judul;
  final String? waktuLokal;
  final String? zonaWaktu;
  final String? pelapor;
  final String? kutipan;
  final bool kutipanTerpotong;
  final String? tautan;

  factory LandslideReport.fromJson(Map<String, dynamic> j) => LandslideReport(
        judul: j['judul'] as String?,
        waktuLokal: j['waktu_lokal'] as String?,
        zonaWaktu: j['zona_waktu'] as String?,
        pelapor: j['pelapor'] as String?,
        kutipan: j['kutipan'] as String?,
        kutipanTerpotong: j['kutipan_terpotong'] as bool? ?? false,
        tautan: j['tautan'] as String?,
      );
}

class VonaNotice {
  const VonaNotice({this.nomor, this.gunung, this.kodeWarna, this.kodeSebelumnya, this.diterbitkanUtc, this.ringkasan, this.deskripsi, this.tautan});

  final String? nomor;
  final String? gunung;
  final String? kodeWarna;
  final String? kodeSebelumnya;
  final String? diterbitkanUtc;
  final String? ringkasan;
  final String? deskripsi;
  final String? tautan;

  factory VonaNotice.fromJson(Map<String, dynamic> j) => VonaNotice(
        nomor: j['nomor'] as String?,
        gunung: j['gunung'] as String?,
        kodeWarna: j['kode_warna'] as String?,
        kodeSebelumnya: j['kode_sebelumnya'] as String?,
        diterbitkanUtc: j['diterbitkan_utc'] as String?,
        ringkasan: j['ringkasan'] as String?,
        deskripsi: j['deskripsi'] as String?,
        tautan: j['tautan'] as String?,
      );
}

/// Pemberitahuan letusan (VEN) terbaru dari MAGMA.
class EruptionNotice {
  const EruptionNotice({this.gunung, this.level, this.waktuLokal, this.zonaWaktu, this.visual, this.instrumental, this.rekomendasi, this.tautan, this.foto});

  final String? gunung;
  final String? level;
  final String? waktuLokal;
  final String? zonaWaktu;
  final String? visual;
  final String? instrumental;
  final String? rekomendasi;
  final String? tautan;
  final String? foto;

  factory EruptionNotice.fromJson(Map<String, dynamic> j) => EruptionNotice(
        gunung: j['gunung'] as String?,
        level: j['level'] as String?,
        waktuLokal: j['waktu_lokal'] as String?,
        zonaWaktu: j['zona_waktu'] as String?,
        visual: j['visual'] as String?,
        instrumental: j['instrumental'] as String?,
        rekomendasi: j['rekomendasi'] as String?,
        tautan: j['tautan'] as String?,
        foto: j['foto'] as String?,
      );
}

/// Laporan aktivitas (VAR) terbaru satu gunung api.
class ActivityReport {
  const ActivityReport({this.gunung, this.tanggal, this.visual, this.klimatologi, this.gempa = const [], this.rekomendasi, this.tautan});

  final String? gunung;
  final String? tanggal;
  final String? visual;
  final String? klimatologi;
  final List<String> gempa;
  final String? rekomendasi;
  final String? tautan;

  factory ActivityReport.fromJson(Map<String, dynamic> j) => ActivityReport(
        gunung: j['gunung'] as String?,
        tanggal: j['tanggal'] as String?,
        visual: j['visual'] as String?,
        klimatologi: j['klimatologi'] as String?,
        gempa: [for (final g in (j['gempa'] as List? ?? const [])) '$g'],
        rekomendasi: j['rekomendasi'] as String?,
        tautan: j['tautan'] as String?,
      );
}

Envelope<T>? _env<T>(Object? j, T Function(Map<String, dynamic>) parse) {
  if (j is! Map || j['data'] is! Map || j['meta'] is! Map) return null;
  try {
    return Envelope(
      data: parse(Map<String, dynamic>.from(j['data'] as Map)),
      meta: Meta.fromJson(Map<String, dynamic>.from(j['meta'] as Map)),
    );
  } catch (_) {
    return null; // satu sumber rusak tidak menjatuhkan yang lain
  }
}

class LatestEvents {
  const LatestEvents({this.quake, this.ground, this.vona, this.eruption, this.raw = const {}});

  final Envelope<QuakeEvent>? quake;
  final Envelope<LandslideReport>? ground;
  final Envelope<VonaNotice>? vona;
  final Envelope<EruptionNotice>? eruption;

  /// Respons backend apa adanya, disimpan untuk cache offline.
  final Map<String, dynamic> raw;

  bool get isEmpty => quake == null && ground == null && vona == null && eruption == null;

  /// True bila isinya snapshot arsip bawaan aplikasi, bukan jawaban server.
  bool get isArchive => [quake?.meta, ground?.meta, vona?.meta, eruption?.meta].any((m) => m?.archive ?? false);

  factory LatestEvents.fromJson(Map<String, dynamic> j) => LatestEvents(
        quake: _env(j['earthquake'], QuakeEvent.fromJson),
        ground: _env(j['ground_movement'], LandslideReport.fromJson),
        vona: _env(j['vona'], VonaNotice.fromJson),
        eruption: _env(j['eruption'], EruptionNotice.fromJson),
        raw: j,
      );

  /// Cache yang dipakai karena jaringan gagal selalu ditandai lama (aturan 8.4).
  LatestEvents markStale() => LatestEvents(
        quake: quake?.markStale(),
        ground: ground?.markStale(),
        vona: vona?.markStale(),
        eruption: eruption?.markStale(),
        raw: raw,
      );
}
