import 'modeller.dart';

const List<String> yorumEtiketleri = [
  'Zamanında geldi',
  'Temiz çalıştı',
  'Uygun fiyat',
  'Güler yüzlü',
  'İşini biliyor',
];

String puanMetni(int puan) =>
    const ['', 'Kötü', 'İdare eder', 'İyi', 'Çok iyi', 'Harika'][puan];

// "Ayşe Yılmaz" yerine "Ayşe Y." yazılır, yorumlar herkese açıktır
String kisaAd(String ad) {
  final p = ad.trim().split(RegExp(r'\s+'));
  return p.length < 2 ? ad.trim() : '${p.first} ${p.last[0]}.';
}

// Biten bir işin herkese açık değerlendirmesi. Kimliği işin kimliğidir,
// yani her işe bir yorum yazılır.
class Yorum {
  const Yorum({
    required this.id,
    required this.ustaId,
    required this.musteriId,
    required this.musteriAdi,
    required this.turId,
    required this.puan,
    required this.zaman,
    this.metin = '',
    this.etiketler = const [],
    this.yanit = '',
  });

  final String id;
  final String ustaId;
  final String musteriId;
  final String musteriAdi;
  final String turId;
  final int puan;
  final DateTime zaman;
  final String metin;
  final List<String> etiketler;
  final String yanit;

  ArizaTuru get tur => turBul(turId);

  Map<String, dynamic> toMap() => {
        'ustaId': ustaId,
        'musteriId': musteriId,
        'musteriAdi': musteriAdi,
        'turId': turId,
        'puan': puan,
        'zaman': zaman.millisecondsSinceEpoch,
        'metin': metin,
        'etiketler': etiketler,
        'yanit': yanit,
      };

  factory Yorum.fromMap(String id, Map<String, dynamic> m) => Yorum(
        id: id,
        ustaId: (m['ustaId'] ?? '') as String,
        musteriId: (m['musteriId'] ?? '') as String,
        musteriAdi: (m['musteriAdi'] ?? '') as String,
        turId: (m['turId'] ?? 'diger') as String,
        puan: (m['puan'] as num? ?? 5).toInt().clamp(1, 5),
        zaman: DateTime.fromMillisecondsSinceEpoch(
            (m['zaman'] as num? ?? 0).toInt()),
        metin: (m['metin'] ?? '') as String,
        etiketler: [for (final x in (m['etiketler'] as List? ?? [])) '$x'],
        yanit: (m['yanit'] ?? '') as String,
      );
}
