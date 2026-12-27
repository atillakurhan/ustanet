import 'package:ariza_takip/models/defter.dart';
import 'package:ariza_takip/models/modeller.dart';
import 'package:ariza_takip/models/sohbet.dart';
import 'package:ariza_takip/models/yorum.dart';
import 'package:ariza_takip/servis/bellek_servis.dart';
import 'package:ariza_takip/servis/servis.dart';
import 'package:ariza_takip/utils/para.dart';
import 'package:flutter_test/flutter_test.dart';

Usta _usta(String id, List<String> uz,
        {double puan = 4, bool onayli = true, bool aktif = true}) =>
    Usta(
        uid: id,
        ad: id,
        telefon: '',
        uzmanliklar: uz,
        onayli: onayli,
        aktif: aktif,
        puan: puan);

void main() {
  final simdi = DateTime(2026, 12, 18, 12, 30); // Cuma

  group('randevu saatleri', () {
    test('bugünün geçmiş saatleri ve pazar günü atlanır', () {
      final bugun = gununSaatleri(DateTime(2026, 12, 18), simdi);
      expect(bugun.map((t) => t.hour), [15, 17]);
      final gunler = secilebilirGunler(simdi);
      expect(gunler.first, DateTime(2026, 12, 18));
      expect(gunler.any((g) => g.weekday == DateTime.sunday), isFalse);
      expect(gunler.contains(DateTime(2026, 12, 20)), isFalse); // pazar
    });

    test('slot anahtarı', () {
      expect(slotAnahtar(DateTime(2026, 1, 5, 9)), '2026010509');
    });
  });

  group('usta önerisi', () {
    test('türe bakan, onaylı, aktif ve boş ustalar puana göre sıralanır', () {
      final ustalar = [
        _usta('a', ['su'], puan: 4.2),
        _usta('b', ['su', 'kombi'], puan: 4.9),
        _usta('c', ['elektrik'], puan: 5),
        _usta('d', ['su'], puan: 5, onayli: false),
        _usta('e', ['su'], puan: 5, aktif: false),
        _usta('f', ['su'], puan: 4.5),
      ];
      final sonuc = uygunUstalar(ustalar, 'su', {'f'});
      expect(sonuc.map((u) => u.uid), ['b', 'a']);
    });
  });

  group('fiyat tahmini', () {
    final kombi = turBul('kombi');
    test('istatistik azsa tablo kullanılır', () {
      final f = fiyatTahmini(
          kombi, const TurIstatistigi(adet: 2, toplamKurus: 400000));
      expect(f.isSayisi, 0);
      expect(f.enAz, kombi.enAz);
      expect(f.ortalama, kombi.ortalama);
    });
    test('yeterli iş varsa gerçek ortalama kullanılır', () {
      final f = fiyatTahmini(
          kombi, const TurIstatistigi(adet: 4, toplamKurus: 800000));
      expect(f.isSayisi, 4);
      expect(f.ortalama, 200000);
      expect(f.enAz, 140000);
      expect(f.enCok, 260000);
    });
  });

  test('puan ortalaması', () {
    Is is_(int? p) => Is.fromMap('x', {'puan': p});
    expect(puanHesapla([is_(5), is_(4), is_(null)]), (4.5, 2));
    expect(puanHesapla([is_(null)]), (0.0, 0));
  });

  test('iş kaydı haritaya yazılıp okunur', () {
    final is_ = Is(
      id: 'abc123xyz',
      musteriId: 'm',
      musteriAdi: 'Ayşe',
      telefon: '0535',
      ilce: 'Kadıköy',
      adres: 'Moda',
      turId: 'klima',
      aciklama: 'Soğutmuyor',
      randevu: DateTime(2026, 12, 19, 11),
      ustaId: 'u',
      ustaAdi: 'Usta',
      durum: IsDurumu.kabul,
      tahminEnAz: 1,
      tahminEnCok: 2,
      olusturma: simdi,
      ucretKurus: 50000,
      odendi: true,
      puan: 4,
      yorum: 'iyi',
    );
    final geri = Is.fromMap(is_.id, is_.toMap());
    expect(geri.toMap(), is_.toMap());
    expect(geri.no, 'ABC123');
    expect(geri.tur.ad, 'Klima');
  });

  test('para okuma', () {
    expect(paraOku('1.250,50'), 125050);
    expect(paraOku('abc'), isNull);
  });

  group('bellek servis', () {
    late BellekServis s;
    setUp(() async {
      s = BellekServis(saat: () => simdi);
      await s.denemeVerisiYukle();
    });

    Future<Kullanici> gir(String eposta) async {
      await s.girisYap(eposta, BellekServis.denemeSifresi);
      return (await s.oturum().first)!.profil!;
    }

    test('yanlış şifre hata verir', () async {
      expect(() => s.girisYap('musteri@deneme.com', 'yanlis'),
          throwsA(isA<ServisHatasi>()));
    });

    test('ikinci yönetici açılamaz', () async {
      expect(await s.yoneticiVarMi(), isTrue);
      expect(
          () => s.kayitOl(
              ad: 'X',
              telefon: '05321112233',
              eposta: 'x@y.com',
              sifre: '123456',
              rol: Rol.yonetici),
          throwsA(isA<ServisHatasi>()));
    });

    test('aynı ustaya aynı saatte ikinci randevu alınamaz, iptalde açılır',
        () async {
      final m = await gir('musteri@deneme.com');
      final ustalar = await s.ustalar().first;
      final emre = ustalar.firstWhere((u) => u.ad == 'Emre Usta');
      final saat = DateTime(2026, 12, 21, 9);
      Is yeni() => Is(
            id: '',
            musteriId: m.uid,
            musteriAdi: m.ad,
            telefon: m.telefon,
            ilce: 'Şişli',
            adres: 'Adres 1',
            turId: 'boya',
            aciklama: 'Duvar boyası',
            randevu: saat,
            ustaId: emre.uid,
            ustaAdi: emre.ad,
            durum: IsDurumu.bekliyor,
            tahminEnAz: 1,
            tahminEnCok: 2,
            olusturma: simdi,
          );
      final id = await s.isOlustur(yeni());
      expect(await s.doluUstalar(saat, [emre.uid]), {emre.uid});
      expect(() => s.isOlustur(yeni()), throwsA(isA<ServisHatasi>()));

      final is_ =
          (await s.musteriIsleri(m.uid).first).firstWhere((i) => i.id == id);
      await s.durumDegistir(is_, IsDurumu.iptal);
      expect(await s.doluUstalar(saat, [emre.uid]), isEmpty);
    });

    test('müşteri işi kabul edemez, usta işi bitirince istatistik artar',
        () async {
      final m = await gir('musteri@deneme.com');
      final bekleyen = (await s.musteriIsleri(m.uid).first)
          .firstWhere((i) => i.durum == IsDurumu.bekliyor);
      expect(() => s.durumDegistir(bekleyen, IsDurumu.kabul),
          throwsA(isA<ServisHatasi>()));

      await gir('usta@deneme.com'); // Ahmet Usta
      final once = await s.istatistik('elektrik');
      await s.durumDegistir(bekleyen, IsDurumu.kabul);
      await s.ucretGir(bekleyen, 90000, odendi: false);
      final ist = await s.istatistik('elektrik');
      expect(ist!.adet, once!.adet + 1);
      expect(ist.toplamKurus, once.toplamKurus + 90000);
      final bitti =
          (await s.tumIsler().first).firstWhere((i) => i.id == bekleyen.id);
      expect(bitti.durum, IsDurumu.tamamlandi);
      expect(bitti.odendi, isFalse);
    });

    test('bütçe: ay özeti işlerden ve deftere yazılanlardan hesaplanır',
        () async {
      final u = await gir('usta@deneme.com');
      final isler = await s.ustaIsleri(u.uid).first;
      final once = ayOzeti(simdi, await s.defter(u.uid).first, isler);
      expect(once.gelir, 1025000);
      expect(once.gider, 343000);
      expect(once.bekleyen.single.ucretKurus, 145000);

      await s.hareketKaydet(
          u.uid,
          Hareket(
              tur: HareketTuru.gider,
              kategoriId: 'yakit',
              tutarKurus: 50000,
              tarih: simdi));
      final sonra = ayOzeti(simdi, await s.defter(u.uid).first, isler);
      expect(sonra.kalan, once.kalan - 50000);
      expect(sonra.giderDagilimi.keys.first.id, 'malzeme');
    });

    test('notlar: sabitlenen başta durur, başkasının defterine yazılamaz',
        () async {
      final u = await gir('usta@deneme.com');
      final d = await s.defter(u.uid).first;
      expect(d.notlar.first.sabit, isTrue);
      await s.notKaydet(u.uid, d.notlar.first.maddeCevir(2));
      expect((await s.defter(u.uid).first).notlar.first.tamamlanan, 3);
      await s.notSil(u.uid, d.notlar.first.id);
      expect((await s.defter(u.uid).first).notlar.length, d.notlar.length - 1);

      await gir('musteri@deneme.com');
      expect(() => s.hedefKaydet(u.uid, 1), throwsA(isA<ServisHatasi>()));
    });

    test('mesajlaşma: karşı tarafa okunmamış görünür, yabancı yazamaz',
        () async {
      final m = await gir('musteri@deneme.com');
      final sohbet = (await s.sohbetlerim(m).first)
          .firstWhere((x) => x.ustaAdi == 'Ahmet Usta');
      await s.sohbetOkundu(sohbet, m.uid);
      await s.mesajGonder(sohbet, m.uid, 'Yarın olur mu?');
      expect((await s.mesajlar(sohbet.id).first).last.metin, 'Yarın olur mu?');

      final u = await gir('usta@deneme.com');
      Future<Sohbet> guncel() async =>
          (await s.sohbetlerim(u).first).firstWhere((x) => x.id == sohbet.id);
      expect((await guncel()).okunmamis(u.uid), isTrue);
      await s.sohbetOkundu(sohbet, u.uid);
      expect((await guncel()).okunmamis(u.uid), isFalse);

      // Teklif: usta verir, kendisi yanıtlayamaz, müşteri kabul eder
      await s.mesajGonder(sohbet, u.uid, 'Hepsi dahil', teklifKurus: 120000);
      final teklif = (await s.mesajlar(sohbet.id).first).last;
      expect(teklif.teklif, isTrue);
      expect(() => s.teklifYanitla(sohbet, teklif, u.uid, kabul: true),
          throwsA(isA<ServisHatasi>()));
      await gir('musteri@deneme.com');
      await s.teklifYanitla(sohbet, teklif, m.uid, kabul: true);
      expect(
          (await s.mesajlar(sohbet.id).first)
              .firstWhere((x) => x.id == teklif.id)
              .teklifDurumu,
          TeklifDurumu.kabul);

      final e = await gir('emre@deneme.com');
      expect(() => s.mesajGonder(sohbet, e.uid, 'x'),
          throwsA(isA<ServisHatasi>()));
    });

    test('değerlendirme: yorum herkese açık, yalnızca usta yanıtlar', () async {
      expect(kisaAd('Ayşe Yılmaz'), 'Ayşe Y.');
      final m = await gir('musteri@deneme.com');
      final biten = (await s.musteriIsleri(m.uid).first)
          .firstWhere((i) => i.durum == IsDurumu.tamamlandi);
      await s.puanVer(biten, 4, 'Güzel iş', etiketler: [yorumEtiketleri.first]);
      final y = (await s.yorumlar(biten.ustaId).first).single;
      expect((y.puan, y.metin, y.musteriAdi), (4, 'Güzel iş', 'Ayşe Y.'));
      expect(() => s.yorumYanitla(y, 'x'), throwsA(isA<ServisHatasi>()));

      await gir('mehmet@deneme.com');
      await s.yorumYanitla(y, 'Teşekkürler');
      expect(
          (await s.yorumlar(biten.ustaId).first).single.yanit, 'Teşekkürler');
    });

    test('usta kendini onaylayamaz, yönetici onaylar', () async {
      await s.cikisYap();
      await s.kayitOl(
          ad: 'Yeni Usta',
          telefon: '05321234567',
          eposta: 'yeni@usta.com',
          sifre: '123456',
          rol: Rol.usta,
          uzmanliklar: ['su']);
      final ben = (await s.oturum().first)!.uid;
      final u = (await s.usta(ben))!;
      expect(u.onayli, isFalse);
      expect(() => s.ustaKaydet(u.copyWith(onayli: true)),
          throwsA(isA<ServisHatasi>()));
      await gir('yonetici@deneme.com');
      await s.ustaKaydet(u.copyWith(onayli: true));
      expect((await s.usta(ben))!.onayli, isTrue);
    });
  });
}
