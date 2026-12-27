import 'package:flutter/material.dart';

enum Rol { musteri, usta, yonetici }

extension RolAd on Rol {
  String get ad => switch (this) {
        Rol.musteri => 'Müşteri',
        Rol.usta => 'Usta',
        Rol.yonetici => 'Yönetici',
      };
}

Rol rolOku(Object? v) =>
    Rol.values.firstWhere((r) => r.name == v, orElse: () => Rol.musteri);

class Kullanici {
  const Kullanici({
    required this.uid,
    required this.ad,
    required this.telefon,
    required this.eposta,
    required this.rol,
  });

  final String uid;
  final String ad;
  final String telefon;
  final String eposta;
  final Rol rol;

  Map<String, dynamic> toMap() => {
        'ad': ad,
        'telefon': telefon,
        'eposta': eposta,
        'rol': rol.name,
      };

  factory Kullanici.fromMap(String uid, Map<String, dynamic> m) => Kullanici(
        uid: uid,
        ad: (m['ad'] ?? '') as String,
        telefon: (m['telefon'] ?? '') as String,
        eposta: (m['eposta'] ?? '') as String,
        rol: rolOku(m['rol']),
      );
}

class ArizaTuru {
  const ArizaTuru(
      this.id, this.ad, this.ikon, this.renk, this.enAz, this.enCok);

  final String id;
  final String ad;
  final IconData ikon;
  final Color renk;

  final int enAz;
  final int enCok;

  int get ortalama => ((enAz + enCok) / 2).round();
}

const List<ArizaTuru> arizaTurleri = [
  ArizaTuru(
      'elektrik', 'Elektrik', Icons.bolt, Color(0xFFF9A825), 80000, 250000),
  ArizaTuru(
      'su', 'Su tesisatı', Icons.water_drop, Color(0xFF1E88E5), 90000, 300000),
  ArizaTuru('kombi', 'Kombi / doğalgaz', Icons.local_fire_department,
      Color(0xFFE53935), 120000, 450000),
  ArizaTuru('klima', 'Klima', Icons.ac_unit, Color(0xFF00ACC1), 100000, 400000),
  ArizaTuru('beyaz', 'Beyaz eşya', Icons.local_laundry_service,
      Color(0xFF8E24AA), 100000, 350000),
  ArizaTuru(
      'elektronik', 'Elektronik', Icons.tv, Color(0xFF3949AB), 70000, 300000),
  ArizaTuru('boya', 'Boya / tadilat', Icons.format_paint, Color(0xFF43A047),
      90000, 400000),
  ArizaTuru('diger', 'Diğer', Icons.handyman, Color(0xFF6D4C41), 70000, 250000),
];

ArizaTuru turBul(String id) =>
    arizaTurleri.firstWhere((t) => t.id == id, orElse: () => arizaTurleri.last);

const List<String> istanbulIlceleri = [
  'Adalar',
  'Arnavutköy',
  'Ataşehir',
  'Avcılar',
  'Bağcılar',
  'Bahçelievler',
  'Bakırköy',
  'Başakşehir',
  'Bayrampaşa',
  'Beşiktaş',
  'Beykoz',
  'Beylikdüzü',
  'Beyoğlu',
  'Büyükçekmece',
  'Çatalca',
  'Çekmeköy',
  'Esenler',
  'Esenyurt',
  'Eyüpsultan',
  'Fatih',
  'Gaziosmanpaşa',
  'Güngören',
  'Kadıköy',
  'Kağıthane',
  'Kartal',
  'Küçükçekmece',
  'Maltepe',
  'Pendik',
  'Sancaktepe',
  'Sarıyer',
  'Silivri',
  'Sultanbeyli',
  'Sultangazi',
  'Şile',
  'Şişli',
  'Tuzla',
  'Ümraniye',
  'Üsküdar',
  'Zeytinburnu',
];

class Usta {
  const Usta({
    required this.uid,
    required this.ad,
    required this.telefon,
    required this.uzmanliklar,
    this.onayli = false,
    this.aktif = true,
    this.puan = 0,
    this.puanSayisi = 0,
  });

  final String uid;
  final String ad;
  final String telefon;

  final List<String> uzmanliklar;
  final bool onayli;
  final bool aktif;
  final double puan;
  final int puanSayisi;

  bool bakar(String turId) => uzmanliklar.contains(turId);
  bool get calisabilir => onayli && aktif;

  Usta copyWith({
    String? ad,
    String? telefon,
    List<String>? uzmanliklar,
    bool? onayli,
    bool? aktif,
    double? puan,
    int? puanSayisi,
  }) =>
      Usta(
        uid: uid,
        ad: ad ?? this.ad,
        telefon: telefon ?? this.telefon,
        uzmanliklar: uzmanliklar ?? this.uzmanliklar,
        onayli: onayli ?? this.onayli,
        aktif: aktif ?? this.aktif,
        puan: puan ?? this.puan,
        puanSayisi: puanSayisi ?? this.puanSayisi,
      );

  Map<String, dynamic> toMap() => {
        'ad': ad,
        'telefon': telefon,
        'uzmanliklar': uzmanliklar,
        'onayli': onayli,
        'aktif': aktif,
        'puan': puan,
        'puanSayisi': puanSayisi,
      };

  factory Usta.fromMap(String uid, Map<String, dynamic> m) => Usta(
        uid: uid,
        ad: (m['ad'] ?? '') as String,
        telefon: (m['telefon'] ?? '') as String,
        uzmanliklar: [for (final x in (m['uzmanliklar'] as List? ?? [])) '$x'],
        onayli: m['onayli'] == true,
        aktif: m['aktif'] != false,
        puan: (m['puan'] as num? ?? 0).toDouble(),
        puanSayisi: (m['puanSayisi'] as num? ?? 0).toInt(),
      );
}

enum IsDurumu { bekliyor, kabul, basladi, tamamlandi, iptal, reddedildi }

extension IsDurumuBilgi on IsDurumu {
  String get ad => switch (this) {
        IsDurumu.bekliyor => 'Usta onayı bekliyor',
        IsDurumu.kabul => 'Randevu onaylandı',
        IsDurumu.basladi => 'Usta çalışıyor',
        IsDurumu.tamamlandi => 'Tamamlandı',
        IsDurumu.iptal => 'İptal edildi',
        IsDurumu.reddedildi => 'Usta gelemiyor',
      };

  Color get renk => switch (this) {
        IsDurumu.bekliyor => const Color(0xFF9A5B00),
        IsDurumu.kabul => const Color(0xFF1862A8),
        IsDurumu.basladi => const Color(0xFF7A3E9D),
        IsDurumu.tamamlandi => const Color(0xFF2E7D4F),
        IsDurumu.iptal => const Color(0xFF5B6B6B),
        IsDurumu.reddedildi => const Color(0xFFC0392B),
      };

  IconData get ikon => switch (this) {
        IsDurumu.bekliyor => Icons.hourglass_top,
        IsDurumu.kabul => Icons.event_available,
        IsDurumu.basladi => Icons.build_circle,
        IsDurumu.tamamlandi => Icons.check_circle,
        IsDurumu.iptal => Icons.cancel,
        IsDurumu.reddedildi => Icons.block,
      };

  bool get acik =>
      this == IsDurumu.bekliyor ||
      this == IsDurumu.kabul ||
      this == IsDurumu.basladi;

  bool get iptalEdilebilir =>
      this == IsDurumu.bekliyor || this == IsDurumu.kabul;
}

IsDurumu durumOku(Object? v) => IsDurumu.values
    .firstWhere((d) => d.name == v, orElse: () => IsDurumu.bekliyor);

class Is {
  const Is({
    required this.id,
    required this.musteriId,
    required this.musteriAdi,
    required this.telefon,
    required this.ilce,
    required this.adres,
    required this.turId,
    required this.aciklama,
    required this.randevu,
    required this.ustaId,
    required this.ustaAdi,
    required this.durum,
    required this.tahminEnAz,
    required this.tahminEnCok,
    required this.olusturma,
    this.ucretKurus = 0,
    this.odendi = false,
    this.puan,
    this.yorum = '',
  });

  final String id;
  final String musteriId;
  final String musteriAdi;
  final String telefon;
  final String ilce;
  final String adres;
  final String turId;
  final String aciklama;
  final DateTime randevu;
  final String ustaId;
  final String ustaAdi;
  final IsDurumu durum;
  final int tahminEnAz;
  final int tahminEnCok;
  final DateTime olusturma;
  final int ucretKurus;
  final bool odendi;
  final int? puan;
  final String yorum;

  ArizaTuru get tur => turBul(turId);

  String get no =>
      id.length <= 6 ? id.toUpperCase() : id.substring(0, 6).toUpperCase();

  String get slotAnahtari => slotAnahtar(randevu);

  Is copyWith({
    String? id,
    IsDurumu? durum,
    int? ucretKurus,
    bool? odendi,
    int? puan,
    String? yorum,
  }) =>
      Is(
        id: id ?? this.id,
        musteriId: musteriId,
        musteriAdi: musteriAdi,
        telefon: telefon,
        ilce: ilce,
        adres: adres,
        turId: turId,
        aciklama: aciklama,
        randevu: randevu,
        ustaId: ustaId,
        ustaAdi: ustaAdi,
        durum: durum ?? this.durum,
        tahminEnAz: tahminEnAz,
        tahminEnCok: tahminEnCok,
        olusturma: olusturma,
        ucretKurus: ucretKurus ?? this.ucretKurus,
        odendi: odendi ?? this.odendi,
        puan: puan ?? this.puan,
        yorum: yorum ?? this.yorum,
      );

  Map<String, dynamic> toMap() => {
        'musteriId': musteriId,
        'musteriAdi': musteriAdi,
        'telefon': telefon,
        'ilce': ilce,
        'adres': adres,
        'turId': turId,
        'aciklama': aciklama,
        'randevu': randevu.millisecondsSinceEpoch,
        'ustaId': ustaId,
        'ustaAdi': ustaAdi,
        'durum': durum.name,
        'tahminEnAz': tahminEnAz,
        'tahminEnCok': tahminEnCok,
        'olusturma': olusturma.millisecondsSinceEpoch,
        'ucretKurus': ucretKurus,
        'odendi': odendi,
        'puan': puan,
        'yorum': yorum,
      };

  factory Is.fromMap(String id, Map<String, dynamic> m) => Is(
        id: id,
        musteriId: (m['musteriId'] ?? '') as String,
        musteriAdi: (m['musteriAdi'] ?? '') as String,
        telefon: (m['telefon'] ?? '') as String,
        ilce: (m['ilce'] ?? '') as String,
        adres: (m['adres'] ?? '') as String,
        turId: (m['turId'] ?? 'diger') as String,
        aciklama: (m['aciklama'] ?? '') as String,
        randevu: DateTime.fromMillisecondsSinceEpoch(
            (m['randevu'] as num? ?? 0).toInt()),
        ustaId: (m['ustaId'] ?? '') as String,
        ustaAdi: (m['ustaAdi'] ?? '') as String,
        durum: durumOku(m['durum']),
        tahminEnAz: (m['tahminEnAz'] as num? ?? 0).toInt(),
        tahminEnCok: (m['tahminEnCok'] as num? ?? 0).toInt(),
        olusturma: DateTime.fromMillisecondsSinceEpoch(
            (m['olusturma'] as num? ?? 0).toInt()),
        ucretKurus: (m['ucretKurus'] as num? ?? 0).toInt(),
        odendi: m['odendi'] == true,
        puan: (m['puan'] as num?)?.toInt(),
        yorum: (m['yorum'] ?? '') as String,
      );
}

const List<int> randevuSaatleri = [9, 11, 13, 15, 17];

const int randevuGunSayisi = 14;

String _iki(int x) => x.toString().padLeft(2, '0');

String slotAnahtar(DateTime t) =>
    '${t.year}${_iki(t.month)}${_iki(t.day)}${_iki(t.hour)}';

List<DateTime> secilebilirGunler(DateTime simdi) {
  final bugun = DateTime(simdi.year, simdi.month, simdi.day);
  return [
    for (var i = 0; i < randevuGunSayisi; i++)
      if (bugun.add(Duration(days: i)).weekday != DateTime.sunday &&
          gununSaatleri(bugun.add(Duration(days: i)), simdi).isNotEmpty)
        bugun.add(Duration(days: i)),
  ];
}

List<DateTime> gununSaatleri(DateTime gun, DateTime simdi) => [
      for (final s in randevuSaatleri)
        if (DateTime(gun.year, gun.month, gun.day, s)
            .isAfter(simdi.add(const Duration(hours: 1))))
          DateTime(gun.year, gun.month, gun.day, s),
    ];

class TurIstatistigi {
  const TurIstatistigi({this.adet = 0, this.toplamKurus = 0});

  final int adet;
  final int toplamKurus;

  int get ortalama => adet == 0 ? 0 : (toplamKurus / adet).round();
}

const int istatistikIcinEnAz = 3;

class FiyatTahmini {
  const FiyatTahmini(this.enAz, this.enCok, this.ortalama, this.isSayisi);

  final int enAz;
  final int enCok;
  final int ortalama;

  final int isSayisi;
}

FiyatTahmini fiyatTahmini(ArizaTuru tur, TurIstatistigi? ist) {
  if (ist != null && ist.adet >= istatistikIcinEnAz) {
    final ort = ist.ortalama;
    return FiyatTahmini(
        (ort * 0.7).round(), (ort * 1.3).round(), ort, ist.adet);
  }
  return FiyatTahmini(tur.enAz, tur.enCok, tur.ortalama, 0);
}

List<Usta> uygunUstalar(
  List<Usta> ustalar,
  String turId,
  Set<String> doluUstaIdleri,
) {
  final liste = [
    for (final u in ustalar)
      if (u.calisabilir && u.bakar(turId) && !doluUstaIdleri.contains(u.uid)) u,
  ];
  liste.sort((a, b) {
    final p = b.puan.compareTo(a.puan);
    if (p != 0) return p;
    return a.ad.compareTo(b.ad);
  });
  return liste;
}

enum IlanTuru { musteri, usta }

IlanTuru ilanTuruOku(Object? v) => IlanTuru.values
    .firstWhere((t) => t.name == v, orElse: () => IlanTuru.musteri);

class Ilan {
  const Ilan({
    required this.id,
    required this.tur,
    required this.sahipId,
    required this.sahipAdi,
    required this.telefon,
    required this.turId,
    required this.baslik,
    required this.aciklama,
    required this.ilce,
    required this.olusturma,
    this.fiyatKurus = 0,
    this.acik = true,
    this.ustlenenId = '',
    this.ustlenenAdi = '',
    this.ustlenenTelefon = '',
  });

  final String id;
  final IlanTuru tur;
  final String sahipId;
  final String sahipAdi;
  final String telefon;

  final String turId;
  final String baslik;
  final String aciklama;
  final String ilce;
  final DateTime olusturma;

  final int fiyatKurus;
  final bool acik;

  final String ustlenenId;
  final String ustlenenAdi;
  final String ustlenenTelefon;

  ArizaTuru get arizaTuru => turBul(turId);
  bool get ustlenildi => ustlenenId.isNotEmpty;

  Ilan copyWith({
    String? id,
    bool? acik,
    String? ustlenenId,
    String? ustlenenAdi,
    String? ustlenenTelefon,
  }) =>
      Ilan(
        id: id ?? this.id,
        tur: tur,
        sahipId: sahipId,
        sahipAdi: sahipAdi,
        telefon: telefon,
        turId: turId,
        baslik: baslik,
        aciklama: aciklama,
        ilce: ilce,
        olusturma: olusturma,
        fiyatKurus: fiyatKurus,
        acik: acik ?? this.acik,
        ustlenenId: ustlenenId ?? this.ustlenenId,
        ustlenenAdi: ustlenenAdi ?? this.ustlenenAdi,
        ustlenenTelefon: ustlenenTelefon ?? this.ustlenenTelefon,
      );

  Map<String, dynamic> toMap() => {
        'tur': tur.name,
        'sahipId': sahipId,
        'sahipAdi': sahipAdi,
        'telefon': telefon,
        'turId': turId,
        'baslik': baslik,
        'aciklama': aciklama,
        'ilce': ilce,
        'olusturma': olusturma.millisecondsSinceEpoch,
        'fiyatKurus': fiyatKurus,
        'acik': acik,
        'ustlenenId': ustlenenId,
        'ustlenenAdi': ustlenenAdi,
        'ustlenenTelefon': ustlenenTelefon,
      };

  factory Ilan.fromMap(String id, Map<String, dynamic> m) => Ilan(
        id: id,
        tur: ilanTuruOku(m['tur']),
        sahipId: (m['sahipId'] ?? '') as String,
        sahipAdi: (m['sahipAdi'] ?? '') as String,
        telefon: (m['telefon'] ?? '') as String,
        turId: (m['turId'] ?? 'diger') as String,
        baslik: (m['baslik'] ?? '') as String,
        aciklama: (m['aciklama'] ?? '') as String,
        ilce: (m['ilce'] ?? '') as String,
        olusturma: DateTime.fromMillisecondsSinceEpoch(
            (m['olusturma'] as num? ?? 0).toInt()),
        fiyatKurus: (m['fiyatKurus'] as num? ?? 0).toInt(),
        acik: m['acik'] != false,
        ustlenenId: (m['ustlenenId'] ?? '') as String,
        ustlenenAdi: (m['ustlenenAdi'] ?? '') as String,
        ustlenenTelefon: (m['ustlenenTelefon'] ?? '') as String,
      );
}

List<Ilan> ilanSirala(Iterable<Ilan> l) =>
    l.toList()..sort((a, b) => b.olusturma.compareTo(a.olusturma));
