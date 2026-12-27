import 'modeller.dart';

// Bir ilan ya da randevu üzerinden müşteri ile usta arasındaki yazışma.
class Sohbet {
  const Sohbet({
    required this.id,
    required this.konu,
    required this.turId,
    required this.musteriId,
    required this.musteriAdi,
    required this.ustaId,
    required this.ustaAdi,
    this.sonMesaj = '',
    this.sonGonderen = '',
    this.sonZaman,
    this.okunduMusteri = 0,
    this.okunduUsta = 0,
  });

  // Aynı ilanda aynı iki kişinin tek sohbeti olur
  factory Sohbet.ilan(Ilan ilan, Kullanici ben) {
    final sahipMusteri = ilan.tur == IlanTuru.musteri;
    return Sohbet(
      id: '${ilan.id}_${ben.uid}',
      konu: ilan.baslik,
      turId: ilan.turId,
      musteriId: sahipMusteri ? ilan.sahipId : ben.uid,
      musteriAdi: sahipMusteri ? ilan.sahipAdi : ben.ad,
      ustaId: sahipMusteri ? ben.uid : ilan.sahipId,
      ustaAdi: sahipMusteri ? ben.ad : ilan.sahipAdi,
    );
  }

  factory Sohbet.is_(Is i) => Sohbet(
        id: 'is_${i.id}',
        konu: '${i.tur.ad} randevusu',
        turId: i.turId,
        musteriId: i.musteriId,
        musteriAdi: i.musteriAdi,
        ustaId: i.ustaId,
        ustaAdi: i.ustaAdi,
      );

  final String id;
  final String konu;
  final String turId;
  final String musteriId;
  final String musteriAdi;
  final String ustaId;
  final String ustaAdi;
  final String sonMesaj;
  final String sonGonderen;
  final DateTime? sonZaman;

  // Tarafların en son baktığı an (milisaniye)
  final int okunduMusteri;
  final int okunduUsta;

  ArizaTuru get tur => turBul(turId);

  String karsiTaraf(String uid) => uid == musteriId ? ustaAdi : musteriAdi;

  bool okunmamis(String uid) =>
      sonZaman != null &&
      sonGonderen != uid &&
      sonZaman!.millisecondsSinceEpoch >
          (uid == musteriId ? okunduMusteri : okunduUsta);

  String okunduAlani(String uid) =>
      uid == musteriId ? 'okunduMusteri' : 'okunduUsta';

  Map<String, dynamic> toMap() => {
        'konu': konu,
        'turId': turId,
        'musteriId': musteriId,
        'musteriAdi': musteriAdi,
        'ustaId': ustaId,
        'ustaAdi': ustaAdi,
        'sonMesaj': sonMesaj,
        'sonGonderen': sonGonderen,
        'sonZaman': sonZaman?.millisecondsSinceEpoch,
        'okunduMusteri': okunduMusteri,
        'okunduUsta': okunduUsta,
      };

  factory Sohbet.fromMap(String id, Map<String, dynamic> m) => Sohbet(
        id: id,
        konu: (m['konu'] ?? '') as String,
        turId: (m['turId'] ?? 'diger') as String,
        musteriId: (m['musteriId'] ?? '') as String,
        musteriAdi: (m['musteriAdi'] ?? '') as String,
        ustaId: (m['ustaId'] ?? '') as String,
        ustaAdi: (m['ustaAdi'] ?? '') as String,
        sonMesaj: (m['sonMesaj'] ?? '') as String,
        sonGonderen: (m['sonGonderen'] ?? '') as String,
        sonZaman: m['sonZaman'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (m['sonZaman'] as num).toInt()),
        okunduMusteri: (m['okunduMusteri'] as num? ?? 0).toInt(),
        okunduUsta: (m['okunduUsta'] as num? ?? 0).toInt(),
      );
}

enum TeklifDurumu { bekliyor, kabul, ret }

class Mesaj {
  const Mesaj({
    this.id = '',
    required this.gonderen,
    required this.metin,
    required this.zaman,
    this.teklifKurus = 0,
    this.teklifDurumu = TeklifDurumu.bekliyor,
  });

  final String id;
  final String gonderen;
  final String metin;
  final DateTime zaman;

  // 0'dan büyükse bu mesaj bir fiyat teklifidir
  final int teklifKurus;
  final TeklifDurumu teklifDurumu;

  bool get teklif => teklifKurus > 0;

  Map<String, dynamic> toMap() => {
        'gonderen': gonderen,
        'metin': metin,
        'zaman': zaman.millisecondsSinceEpoch,
        if (teklif) 'teklifKurus': teklifKurus,
        if (teklif) 'teklifDurumu': teklifDurumu.name,
      };

  factory Mesaj.fromMap(String id, Map<String, dynamic> m) => Mesaj(
        id: id,
        gonderen: (m['gonderen'] ?? '') as String,
        metin: (m['metin'] ?? '') as String,
        zaman: DateTime.fromMillisecondsSinceEpoch(
            (m['zaman'] as num? ?? 0).toInt()),
        teklifKurus: (m['teklifKurus'] as num? ?? 0).toInt(),
        teklifDurumu: TeklifDurumu.values.firstWhere(
            (d) => d.name == m['teklifDurumu'],
            orElse: () => TeklifDurumu.bekliyor),
      );
}

const int mesajEnUzun = 1000;

// Mesaj yazılmamış sohbetler listede görünmez, yeni olan başta durur
List<Sohbet> sohbetSirala(Iterable<Sohbet> l) =>
    l.where((s) => s.sonZaman != null).toList()
      ..sort((a, b) => b.sonZaman!.compareTo(a.sonZaman!));
