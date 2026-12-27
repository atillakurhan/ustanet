import 'package:flutter/material.dart';

import 'modeller.dart';

// Ustanın kendi defteri: elle girdiği gelir gider kayıtları, notları ve
// aylık kazanç hedefi. Biten işlerin ücretleri buraya yazılmaz, işlerden
// hesaplanır.

enum HareketTuru { gelir, gider }

class Kategori {
  const Kategori(this.id, this.ad, this.ikon, this.renk, this.tur);

  final String id;
  final String ad;
  final IconData ikon;
  final Color renk;
  final HareketTuru tur;
}

const List<Kategori> kategoriler = [
  Kategori('malzeme', 'Malzeme', Icons.inventory_2, Color(0xFF1E88E5),
      HareketTuru.gider),
  Kategori('yakit', 'Yakıt / yol', Icons.local_gas_station, Color(0xFFE53935),
      HareketTuru.gider),
  Kategori(
      'alet', 'Alet', Icons.construction, Color(0xFF8E24AA), HareketTuru.gider),
  Kategori(
      'yemek', 'Yemek', Icons.restaurant, Color(0xFF43A047), HareketTuru.gider),
  Kategori('fatura', 'Vergi / fatura', Icons.receipt_long, Color(0xFF3949AB),
      HareketTuru.gider),
  Kategori('gider', 'Diğer gider', Icons.more_horiz, Color(0xFF6D4C41),
      HareketTuru.gider),
  Kategori(
      'ekis', 'Ek iş', Icons.handyman, Color(0xFF1B6F6B), HareketTuru.gelir),
  Kategori('satis', 'Malzeme satışı', Icons.sell, Color(0xFF00897B),
      HareketTuru.gelir),
  Kategori('gelir', 'Diğer gelir', Icons.add_card, Color(0xFF2E7D4F),
      HareketTuru.gelir),
];

Kategori kategoriBul(String id, HareketTuru tur) =>
    kategoriler.firstWhere((k) => k.id == id && k.tur == tur,
        orElse: () => kategoriler.lastWhere((k) => k.tur == tur));

class Hareket {
  const Hareket({
    this.id = '',
    required this.tur,
    required this.kategoriId,
    required this.tutarKurus,
    required this.tarih,
    this.aciklama = '',
  });

  final String id;
  final HareketTuru tur;
  final String kategoriId;
  final int tutarKurus;
  final DateTime tarih;
  final String aciklama;

  Kategori get kategori => kategoriBul(kategoriId, tur);

  Map<String, dynamic> toMap() => {
        'tur': tur.name,
        'kategoriId': kategoriId,
        'tutarKurus': tutarKurus,
        'tarih': tarih.millisecondsSinceEpoch,
        'aciklama': aciklama,
      };

  factory Hareket.fromMap(String id, Map<String, dynamic> m) => Hareket(
        id: id,
        tur: m['tur'] == 'gelir' ? HareketTuru.gelir : HareketTuru.gider,
        kategoriId: (m['kategoriId'] ?? '') as String,
        tutarKurus: (m['tutarKurus'] as num? ?? 0).toInt(),
        tarih: DateTime.fromMillisecondsSinceEpoch(
            (m['tarih'] as num? ?? 0).toInt()),
        aciklama: (m['aciklama'] ?? '') as String,
      );
}

class NotMaddesi {
  const NotMaddesi(this.metin, [this.tamam = false]);

  final String metin;
  final bool tamam;
}

const List<Color> notRenkleri = [
  Color(0xFFFFFFFF),
  Color(0xFFDFF2EC),
  Color(0xFFFFF1C9),
  Color(0xFFE2EEFB),
  Color(0xFFFCE4DE),
];

class UstaNotu {
  const UstaNotu({
    this.id = '',
    this.baslik = '',
    this.metin = '',
    this.maddeler = const [],
    this.renk = 0,
    this.sabit = false,
    this.hatirlat,
    this.isId = '',
    required this.guncelleme,
  });

  final String id;
  final String baslik;
  final String metin;
  final List<NotMaddesi> maddeler;
  final int renk;
  final bool sabit;
  final DateTime? hatirlat;

  // Bir işe bağlı notsa o işin numarası
  final String isId;
  final DateTime guncelleme;

  int get tamamlanan => maddeler.where((m) => m.tamam).length;

  UstaNotu maddeCevir(int sira) => UstaNotu(
        id: id,
        baslik: baslik,
        metin: metin,
        maddeler: [
          for (final (i, m) in maddeler.indexed)
            i == sira ? NotMaddesi(m.metin, !m.tamam) : m,
        ],
        renk: renk,
        sabit: sabit,
        hatirlat: hatirlat,
        isId: isId,
        guncelleme: guncelleme,
      );

  Map<String, dynamic> toMap() => {
        'baslik': baslik,
        'metin': metin,
        'maddeler': [
          for (final m in maddeler) {'metin': m.metin, 'tamam': m.tamam}
        ],
        'renk': renk,
        'sabit': sabit,
        'hatirlat': hatirlat?.millisecondsSinceEpoch,
        'isId': isId,
        'guncelleme': guncelleme.millisecondsSinceEpoch,
      };

  factory UstaNotu.fromMap(String id, Map<String, dynamic> m) => UstaNotu(
        id: id,
        baslik: (m['baslik'] ?? '') as String,
        metin: (m['metin'] ?? '') as String,
        maddeler: [
          for (final x in (m['maddeler'] as List? ?? []))
            NotMaddesi('${(x as Map)['metin'] ?? ''}', x['tamam'] == true),
        ],
        renk:
            ((m['renk'] as num? ?? 0).toInt()).clamp(0, notRenkleri.length - 1),
        sabit: m['sabit'] == true,
        hatirlat: m['hatirlat'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (m['hatirlat'] as num).toInt()),
        isId: (m['isId'] ?? '') as String,
        guncelleme: DateTime.fromMillisecondsSinceEpoch(
            (m['guncelleme'] as num? ?? 0).toInt()),
      );
}

class UstaDefteri {
  const UstaDefteri({
    this.hedefKurus = 0,
    this.hareketler = const [],
    this.notlar = const [],
  });

  final int hedefKurus;
  final List<Hareket> hareketler;
  final List<UstaNotu> notlar;

  UstaNotu? isNotu(String isId) =>
      notlar.where((n) => n.isId == isId).firstOrNull;

  factory UstaDefteri.fromMap(Map<String, dynamic> m) {
    Iterable<MapEntry<String, Map<String, dynamic>>> oku(Object? v) =>
        (v as Map? ?? {}).entries.map((e) =>
            MapEntry('${e.key}', Map<String, dynamic>.from(e.value as Map)));
    return UstaDefteri(
      hedefKurus: (m['hedefKurus'] as num? ?? 0).toInt(),
      hareketler: [
        for (final e in oku(m['hareketler'])) Hareket.fromMap(e.key, e.value)
      ]..sort((a, b) => b.tarih.compareTo(a.tarih)),
      notlar: [
        for (final e in oku(m['notlar'])) UstaNotu.fromMap(e.key, e.value)
      ]..sort((a, b) => a.sabit == b.sabit
          ? b.guncelleme.compareTo(a.guncelleme)
          : (a.sabit ? -1 : 1)),
    );
  }
}

// Bütçe listesindeki bir satır: ya elle girilmiş kayıt ya da biten bir iş
class ButceSatiri {
  const ButceSatiri({this.hareket, this.is_});

  final Hareket? hareket;
  final Is? is_;

  bool get gelir => is_ != null || hareket!.tur == HareketTuru.gelir;
  int get tutar => is_?.ucretKurus ?? hareket!.tutarKurus;
  DateTime get tarih => is_?.randevu ?? hareket!.tarih;
}

class AyOzeti {
  const AyOzeti(this.ay, this.satirlar, this.bekleyen);

  final DateTime ay;
  final List<ButceSatiri> satirlar;

  // İşi bitmiş, parası henüz alınmamış
  final List<Is> bekleyen;

  int get gelir =>
      satirlar.where((s) => s.gelir).fold(0, (t, s) => t + s.tutar);
  int get gider =>
      satirlar.where((s) => !s.gelir).fold(0, (t, s) => t + s.tutar);
  int get kalan => gelir - gider;

  Map<Kategori, int> get giderDagilimi {
    final m = <Kategori, int>{};
    for (final s in satirlar) {
      if (s.gelir) continue;
      m[s.hareket!.kategori] = (m[s.hareket!.kategori] ?? 0) + s.tutar;
    }
    return Map.fromEntries(
        m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }
}

AyOzeti ayOzeti(DateTime ay, UstaDefteri defter, List<Is> isler) {
  bool buAy(DateTime t) => t.year == ay.year && t.month == ay.month;
  final biten = isler
      .where((i) => i.durum == IsDurumu.tamamlandi && buAy(i.randevu))
      .toList();
  return AyOzeti(
    DateTime(ay.year, ay.month),
    [
      for (final i in biten)
        if (i.odendi && i.ucretKurus > 0) ButceSatiri(is_: i),
      for (final h in defter.hareketler)
        if (buAy(h.tarih)) ButceSatiri(hareket: h),
    ]..sort((a, b) => b.tarih.compareTo(a.tarih)),
    [
      for (final i in biten)
        if (!i.odendi && i.ucretKurus > 0) i
    ],
  );
}
