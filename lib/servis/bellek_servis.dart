import 'dart:async';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../models/sohbet.dart';
import '../models/yorum.dart';
import 'servis.dart';

class BellekServis implements Servis {
  BellekServis({DateTime Function()? saat}) : _saat = saat ?? DateTime.now;

  final DateTime Function() _saat;

  final Map<String, Kullanici> _kullanicilar = {};
  final Map<String, String> _sifreler = {};
  final Map<String, Usta> _ustalar = {};
  final Map<String, Is> _isler = {};
  final Set<String> _doluluk = {};
  final Map<String, TurIstatistigi> _istatistik = {};
  final Map<String, Ilan> _ilanlar = {};
  final Map<String, Map<String, dynamic>> _defterler = {};
  final Map<String, Map<String, dynamic>> _sohbetler = {};
  final Map<String, List<Mesaj>> _mesajlar = {};
  final Map<String, Yorum> _yorumlar = {};
  String? _girisli;
  int _sayac = 0;

  final _degisti = StreamController<void>.broadcast();

  @override
  bool get denemeModu => true;

  void _bildir() => _degisti.add(null);

  Stream<T> _izle<T>(T Function() deger) async* {
    yield deger();
    await for (final _ in _degisti.stream) {
      yield deger();
    }
  }

  Kullanici? get _ben => _girisli == null ? null : _kullanicilar[_girisli];

  @override
  Stream<Oturum?> oturum() =>
      _izle(() => _girisli == null ? null : Oturum(_girisli!, _ben));

  @override
  Future<void> girisYap(String eposta, String sifre) async {
    final e = eposta.trim().toLowerCase();
    if (_sifreler[e] != sifre) {
      throw const ServisHatasi('E-posta ya da şifre hatalı.');
    }
    _girisli = _kullanicilar.values.firstWhere((k) => k.eposta == e).uid;
    _bildir();
  }

  @override
  Future<void> kayitOl({
    required String ad,
    required String telefon,
    required String eposta,
    required String sifre,
    required Rol rol,
    List<String> uzmanliklar = const [],
  }) async {
    final e = eposta.trim().toLowerCase();
    if (_sifreler.containsKey(e)) {
      throw const ServisHatasi('Bu e-posta ile zaten bir hesap var.');
    }
    if (sifre.length < 6) {
      throw const ServisHatasi('Şifre en az 6 karakter olmalı.');
    }
    if (rol == Rol.yonetici && await yoneticiVarMi()) {
      throw const ServisHatasi('Yönetici hesabı zaten var.');
    }
    final uid = 'k${++_sayac}';
    _sifreler[e] = sifre;
    _kullanicilar[uid] = Kullanici(
      uid: uid,
      ad: ad.trim(),
      telefon: telefon.trim(),
      eposta: e,
      rol: rol,
    );
    if (rol == Rol.usta) {
      _ustalar[uid] = Usta(
        uid: uid,
        ad: ad.trim(),
        telefon: telefon.trim(),
        uzmanliklar: uzmanliklar,
      );
    }
    _girisli = uid;
    _bildir();
  }

  @override
  Future<void> sifreSifirla(String eposta) async {}

  @override
  Future<void> cikisYap() async {
    _girisli = null;
    _bildir();
  }

  @override
  Future<bool> yoneticiVarMi() async =>
      _kullanicilar.values.any((k) => k.rol == Rol.yonetici);

  @override
  Stream<List<Usta>> ustalar() => _izle(() {
        final l = _ustalar.values.toList()
          ..sort((a, b) => a.ad.compareTo(b.ad));
        return l;
      });

  @override
  Future<Usta?> usta(String uid) async => _ustalar[uid];

  @override
  Future<void> ustaKaydet(Usta usta) async {
    final ben = _ben;
    final eski = _ustalar[usta.uid];
    if (ben == null) throw const ServisHatasi('Giriş yapın.');
    final yonetici = ben.rol == Rol.yonetici;
    if (!yonetici && (ben.uid != usta.uid || eski?.onayli != usta.onayli)) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    _ustalar[usta.uid] = usta;
    _bildir();
  }

  List<Is> _sirala(Iterable<Is> l) =>
      l.toList()..sort((a, b) => b.randevu.compareTo(a.randevu));

  @override
  Stream<List<Is>> musteriIsleri(String uid) =>
      _izle(() => _sirala(_isler.values.where((i) => i.musteriId == uid)));

  @override
  Stream<List<Is>> ustaIsleri(String uid) =>
      _izle(() => _sirala(_isler.values.where((i) => i.ustaId == uid)));

  @override
  Stream<List<Is>> tumIsler() => _izle(() => _sirala(_isler.values));

  @override
  Future<Set<String>> doluUstalar(
      DateTime saat, Iterable<String> ustaIdleri) async {
    final s = slotAnahtar(saat);
    return {
      for (final id in ustaIdleri)
        if (_doluluk.contains('${id}_$s')) id,
    };
  }

  @override
  Future<String> isOlustur(Is yeni) async {
    final ben = _ben;
    if (ben == null || ben.uid != yeni.musteriId) {
      throw const ServisHatasi('Giriş yapın.');
    }
    final kilit = '${yeni.ustaId}_${yeni.slotAnahtari}';
    if (_doluluk.contains(kilit)) {
      throw const ServisHatasi(
          'Bu saat az önce doldu. Lütfen başka bir saat seçin.');
    }
    final id = 'is${(++_sayac).toString().padLeft(4, '0')}';
    _doluluk.add(kilit);
    _isler[id] = yeni.copyWith(id: id, durum: IsDurumu.bekliyor);
    _bildir();
    return id;
  }

  void _yetkili(Is is_) {
    final ben = _ben;
    if (ben == null ||
        !(ben.rol == Rol.yonetici ||
            ben.uid == is_.musteriId ||
            ben.uid == is_.ustaId)) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
  }

  @override
  Future<void> durumDegistir(Is is_, IsDurumu yeni) async {
    _yetkili(is_);
    final ben = _ben!;
    if (ben.uid == is_.musteriId &&
        ben.rol != Rol.yonetici &&
        yeni != IsDurumu.iptal) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    final guncel = _isler[is_.id]!;
    _isler[is_.id] = guncel.copyWith(durum: yeni);
    if (!yeni.acik) _doluluk.remove('${is_.ustaId}_${is_.slotAnahtari}');
    _bildir();
  }

  @override
  Future<void> ucretGir(Is is_, int ucretKurus, {required bool odendi}) async {
    _yetkili(is_);
    final guncel = _isler[is_.id]!;
    final ilkKez = guncel.durum != IsDurumu.tamamlandi;
    _isler[is_.id] = guncel.copyWith(
      durum: IsDurumu.tamamlandi,
      ucretKurus: ucretKurus,
      odendi: odendi,
    );
    _doluluk.remove('${is_.ustaId}_${is_.slotAnahtari}');
    if (ilkKez && ucretKurus > 0) {
      final e = _istatistik[is_.turId] ?? const TurIstatistigi();
      _istatistik[is_.turId] = TurIstatistigi(
        adet: e.adet + 1,
        toplamKurus: e.toplamKurus + ucretKurus,
      );
    }
    _bildir();
  }

  @override
  Future<void> odemeAlindi(Is is_, bool odendi) async {
    _yetkili(is_);
    _isler[is_.id] = _isler[is_.id]!.copyWith(odendi: odendi);
    _bildir();
  }

  @override
  Future<void> puanVer(Is is_, int puan, String yorum,
      {List<String> etiketler = const []}) async {
    _yetkili(is_);
    _yorumYaz(is_, puan, yorum, etiketler, _saat());
    _isler[is_.id] = _isler[is_.id]!.copyWith(puan: puan, yorum: yorum);
    final u = _ustalar[is_.ustaId];
    if (u != null) {
      final (ort, adet) =
          puanHesapla(_isler.values.where((i) => i.ustaId == u.uid));
      _ustalar[u.uid] = u.copyWith(puan: ort, puanSayisi: adet);
    }
    _bildir();
  }

  void _yorumYaz(
      Is i, int puan, String metin, List<String> etiketler, DateTime zaman,
      [String yanit = '']) {
    _yorumlar[i.id] = Yorum(
      id: i.id,
      ustaId: i.ustaId,
      musteriId: i.musteriId,
      musteriAdi: kisaAd(i.musteriAdi),
      turId: i.turId,
      puan: puan,
      zaman: zaman,
      metin: metin.trim(),
      etiketler: etiketler,
      yanit: yanit,
    );
  }

  @override
  Stream<List<Yorum>> yorumlar(String ustaId) => _izle(() => [
        for (final y in _yorumlar.values)
          if (y.ustaId == ustaId) y
      ]..sort((a, b) => b.zaman.compareTo(a.zaman)));

  @override
  Future<void> yorumYanitla(Yorum yorum, String yanit) async {
    if (_ben?.uid != yorum.ustaId) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    _yorumlar[yorum.id] = Yorum.fromMap(
        yorum.id, {..._yorumlar[yorum.id]!.toMap(), 'yanit': yanit.trim()});
    _bildir();
  }

  bool _onayliUsta(String uid) => _ustalar[uid]?.onayli == true;

  @override
  Stream<List<Ilan>> ilanlar({IlanTuru? tur}) => _izle(() =>
      ilanSirala(_ilanlar.values.where((i) => tur == null || i.tur == tur)));

  @override
  Stream<List<Ilan>> benimIlanlarim(String uid) =>
      _izle(() => ilanSirala(_ilanlar.values.where((i) => i.sahipId == uid)));

  @override
  Stream<List<Ilan>> ustlendigimIlanlar(String uid) => _izle(
      () => ilanSirala(_ilanlar.values.where((i) => i.ustlenenId == uid)));

  @override
  Future<void> ilanVer(Ilan ilan) async {
    final ben = _ben;
    if (ben == null || ben.uid != ilan.sahipId) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    if (ilan.tur == IlanTuru.usta && !_onayliUsta(ben.uid)) {
      throw const ServisHatasi(
          'Hizmet ilanı için usta hesabınızın onaylanması gerekir.');
    }
    final id = 'ilan${++_sayac}';
    _ilanlar[id] = ilan.copyWith(id: id, acik: true, ustlenenId: '');
    _bildir();
  }

  @override
  Future<void> ilanUstlen(Ilan ilan, Usta usta) async {
    final ben = _ben;
    final guncel = _ilanlar[ilan.id];
    if (ben == null || ben.uid != usta.uid || !_onayliUsta(ben.uid)) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    if (guncel == null || !guncel.acik || guncel.tur != IlanTuru.musteri) {
      throw const ServisHatasi('Bu ilan artık açık değil.');
    }
    _ilanlar[ilan.id] = guncel.copyWith(
      acik: false,
      ustlenenId: usta.uid,
      ustlenenAdi: usta.ad,
      ustlenenTelefon: usta.telefon,
    );
    _bildir();
  }

  @override
  Future<void> ilanKapat(Ilan ilan) async {
    final ben = _ben;
    final guncel = _ilanlar[ilan.id];
    if (guncel == null) return;
    if (ben == null || (ben.uid != guncel.sahipId && ben.rol != Rol.yonetici)) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    _ilanlar[ilan.id] = guncel.copyWith(acik: false);
    _bildir();
  }

  @override
  Future<void> ilanSil(Ilan ilan) async {
    final ben = _ben;
    final guncel = _ilanlar[ilan.id];
    if (guncel == null) return;
    if (ben == null || (ben.uid != guncel.sahipId && ben.rol != Rol.yonetici)) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    _ilanlar.remove(ilan.id);
    _bildir();
  }

  @override
  Future<TurIstatistigi?> istatistik(String turId) async => _istatistik[turId];

  @override
  Future<Map<String, TurIstatistigi>> tumIstatistikler() async =>
      Map.of(_istatistik);

  @override
  Stream<UstaDefteri> defter(String uid) =>
      _izle(() => UstaDefteri.fromMap(_defterler[uid] ?? const {}));

  Map<String, dynamic> _defterim(String uid) {
    if (_ben?.uid != uid) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
    return _defterler.putIfAbsent(
        uid,
        () => {
              'hareketler': <String, dynamic>{},
              'notlar': <String, dynamic>{},
            });
  }

  void _defterYaz(String uid, String bolum, String id, Map<String, dynamic> m) {
    final b = _defterim(uid)[bolum] as Map<String, dynamic>;
    b[id.isEmpty ? 'd${++_sayac}' : id] = m;
    _bildir();
  }

  @override
  Future<void> hedefKaydet(String uid, int hedefKurus) async {
    _defterim(uid)['hedefKurus'] = hedefKurus;
    _bildir();
  }

  @override
  Future<void> hareketKaydet(String uid, Hareket hareket) async =>
      _defterYaz(uid, 'hareketler', hareket.id, hareket.toMap());

  @override
  Future<void> hareketSil(String uid, String id) async {
    (_defterim(uid)['hareketler'] as Map).remove(id);
    _bildir();
  }

  @override
  Future<void> notKaydet(String uid, UstaNotu not) async =>
      _defterYaz(uid, 'notlar', not.id, not.toMap());

  @override
  Future<void> notSil(String uid, String id) async {
    (_defterim(uid)['notlar'] as Map).remove(id);
    _bildir();
  }

  @override
  Stream<List<Sohbet>> sohbetlerim(Kullanici ben) => _izle(() => sohbetSirala([
        for (final e in _sohbetler.entries)
          if (e.value['musteriId'] == ben.uid || e.value['ustaId'] == ben.uid)
            Sohbet.fromMap(e.key, e.value),
      ]));

  void _sohbetYetkisi(Sohbet s) {
    final uid = _ben?.uid;
    if (uid == null || (uid != s.musteriId && uid != s.ustaId)) {
      throw const ServisHatasi('Bu işlem için yetkiniz yok.');
    }
  }

  @override
  Future<void> sohbetAc(Sohbet sohbet) async {
    _sohbetYetkisi(sohbet);
    _sohbetler.putIfAbsent(sohbet.id, sohbet.toMap);
  }

  @override
  Stream<List<Mesaj>> mesajlar(String sohbetId) =>
      _izle(() => [...?_mesajlar[sohbetId]]);

  @override
  Future<void> mesajGonder(Sohbet sohbet, String uid, String metin,
      {int teklifKurus = 0}) async {
    await sohbetAc(sohbet);
    _mesajYaz(sohbet, uid, metin, _saat(), teklifKurus);
  }

  @override
  Future<void> teklifYanitla(Sohbet sohbet, Mesaj teklif, String uid,
      {required bool kabul}) async {
    _sohbetYetkisi(sohbet);
    if (teklif.gonderen == uid) {
      throw const ServisHatasi('Kendi teklifinizi yanıtlayamazsınız.');
    }
    _teklifDurumu(
        sohbet.id, teklif.id, kabul ? TeklifDurumu.kabul : TeklifDurumu.ret);
    await mesajGonder(
        sohbet, uid, kabul ? 'Teklifi kabul ettim.' : 'Teklif uymadı.');
  }

  void _teklifDurumu(String sohbetId, String mesajId, TeklifDurumu durum) {
    final l = _mesajlar[sohbetId]!;
    final i = l.indexWhere((m) => m.id == mesajId);
    l[i] =
        Mesaj.fromMap(mesajId, {...l[i].toMap(), 'teklifDurumu': durum.name});
  }

  void _mesajYaz(Sohbet s, String uid, String metin, DateTime zaman,
      [int teklifKurus = 0]) {
    (_mesajlar[s.id] ??= []).add(Mesaj(
        id: 'm${++_sayac}',
        gonderen: uid,
        metin: metin,
        zaman: zaman,
        teklifKurus: teklifKurus));
    _sohbetler[s.id]!.addAll({
      'sonMesaj': teklifKurus > 0 ? 'Fiyat teklifi gönderdi' : metin,
      'sonGonderen': uid,
      'sonZaman': zaman.millisecondsSinceEpoch,
    });
    _bildir();
  }

  @override
  Future<void> sohbetOkundu(Sohbet sohbet, String uid) async {
    _sohbetYetkisi(sohbet);
    _sohbetler[sohbet.id]?[sohbet.okunduAlani(uid)] =
        _saat().millisecondsSinceEpoch;
    _bildir();
  }

  static const denemeHesaplari = {
    Rol.yonetici: 'yonetici@deneme.com',
    Rol.usta: 'usta@deneme.com',
    Rol.musteri: 'musteri@deneme.com',
  };

  static const denemeSifresi = '123456';

  Future<void> denemeVerisiYukle() async {
    await kayitOl(
        ad: 'Armoni (Yönetici)',
        telefon: '0555 000 00 11',
        eposta: denemeHesaplari[Rol.yonetici]!,
        sifre: denemeSifresi,
        rol: Rol.yonetici);
    final ustaBilgi = [
      ('Ahmet Usta', ['elektrik', 'elektronik'], denemeHesaplari[Rol.usta]!),
      ('Mehmet Usta', ['su', 'kombi'], 'mehmet@deneme.com'),
      ('Hüseyin Usta', ['klima', 'beyaz', 'kombi'], 'huseyin@deneme.com'),
      ('Emre Usta', ['boya', 'diger', 'su'], 'emre@deneme.com'),
      ('Kemal Usta', ['beyaz', 'elektronik'], 'kemal@deneme.com'),
      ('Serkan Usta', ['klima', 'elektrik'], 'serkan@deneme.com'),
    ];
    final puanlar = [4.8, 4.6, 4.9, 4.4, 4.7, 4.5];
    for (var i = 0; i < ustaBilgi.length; i++) {
      final (ad, uz, ep) = ustaBilgi[i];
      await kayitOl(
          ad: ad,
          telefon: '0555 000 00 ${30 + i}',
          eposta: ep,
          sifre: denemeSifresi,
          rol: Rol.usta,
          uzmanliklar: uz);
      final uid = _girisli!;
      _ustalar[uid] = _ustalar[uid]!
          .copyWith(onayli: true, puan: puanlar[i], puanSayisi: 5 + i);
    }
    await kayitOl(
        ad: 'Burak Usta',
        telefon: '0555 000 00 12',
        eposta: 'burak@deneme.com',
        sifre: denemeSifresi,
        rol: Rol.usta,
        uzmanliklar: ['su', 'boya']);
    await kayitOl(
        ad: 'Ayşe Yılmaz',
        telefon: '0555 000 00 13',
        eposta: denemeHesaplari[Rol.musteri]!,
        sifre: denemeSifresi,
        rol: Rol.musteri);
    final musteri = _ben!;
    final simdi = _saat();
    final ahmet = _ustalar.values.firstWhere((u) => u.ad == 'Ahmet Usta');
    final mehmet = _ustalar.values.firstWhere((u) => u.ad == 'Mehmet Usta');

    Is ornek(Usta u, String tur, String aciklama, DateTime randevu) => Is(
          id: '',
          musteriId: musteri.uid,
          musteriAdi: musteri.ad,
          telefon: musteri.telefon,
          ilce: 'Kadıköy',
          adres: 'Moda Cad. No: 12 D: 4',
          turId: tur,
          aciklama: aciklama,
          randevu: randevu,
          ustaId: u.uid,
          ustaAdi: u.ad,
          durum: IsDurumu.bekliyor,
          tahminEnAz: turBul(tur).enAz,
          tahminEnCok: turBul(tur).enCok,
          olusturma: simdi,
        );

    final gecen = DateTime(simdi.year, simdi.month, simdi.day - 5, 11);
    final id1 = await isOlustur(
        ornek(mehmet, 'su', 'Mutfak lavabosunun altından su sızıyor.', gecen));
    final yarin = DateTime(simdi.year, simdi.month, simdi.day + 1, 13);
    await isOlustur(ornek(
        ahmet, 'elektrik', 'Salondaki prizlerden ikisi çalışmıyor.', yarin));
    _girisli = mehmet.uid;
    await ucretGir(_isler[id1]!, 150000, odendi: true);
    _girisli = musteri.uid;
    await puanVer(_isler[id1]!, 5, 'Çok hızlı geldi, teşekkürler.');
    await ilanVer(Ilan(
      id: '',
      tur: IlanTuru.musteri,
      sahipId: musteri.uid,
      sahipAdi: musteri.ad,
      telefon: musteri.telefon,
      turId: 'boya',
      baslik: 'Salon ve koridor boyanacak',
      aciklama: 'Yaklaşık 40 m² salon ve koridor. Hafta sonu yapılabilir.',
      ilce: 'Kadıköy',
      fiyatKurus: 800000,
      olusturma: simdi.subtract(const Duration(hours: 3)),
    ));
    _girisli = mehmet.uid;
    await ilanVer(Ilan(
      id: '',
      tur: IlanTuru.usta,
      sahipId: mehmet.uid,
      sahipAdi: mehmet.ad,
      telefon: mehmet.telefon,
      turId: 'kombi',
      baslik: 'Kombi bakımı ve petek temizliği',
      aciklama:
          'Kış öncesi kombi bakımı, petek temizliği ve su kaçağı tespiti.',
      ilce: 'Üsküdar',
      fiyatKurus: 120000,
      olusturma: simdi.subtract(const Duration(days: 1)),
    ));

    Usta ustaBul(String ad) => _ustalar.values.firstWhere((u) => u.ad == ad);
    final huseyin = ustaBul('Hüseyin Usta');
    final kemal = ustaBul('Kemal Usta');
    final serkan = ustaBul('Serkan Usta');
    await kayitOl(
        ad: 'Zeynep Kaya',
        telefon: '0555 000 00 14',
        eposta: 'zeynep@deneme.com',
        sifre: denemeSifresi,
        rol: Rol.musteri);
    final zeynep = _ben!;

    Is zeynepIsi(Usta u, String tur, String aciklama, DateTime randevu) => Is(
          id: '',
          musteriId: zeynep.uid,
          musteriAdi: zeynep.ad,
          telefon: zeynep.telefon,
          ilce: 'Ataşehir',
          adres: 'Barbaros Mah. Lale Sok. No: 7 D: 9',
          turId: tur,
          aciklama: aciklama,
          randevu: randevu,
          ustaId: u.uid,
          ustaAdi: u.ad,
          durum: IsDurumu.bekliyor,
          tahminEnAz: turBul(tur).enAz,
          tahminEnCok: turBul(tur).enCok,
          olusturma: simdi,
        );

    final id2 = await isOlustur(zeynepIsi(
        huseyin,
        'klima',
        'Klima soğutmuyor, iç ünite damlatıyor.',
        DateTime(simdi.year, simdi.month, simdi.day - 3, 15)));
    final id3 = await isOlustur(zeynepIsi(
        kemal,
        'beyaz',
        'Çamaşır makinesi suyu boşaltmıyor.',
        DateTime(simdi.year, simdi.month, simdi.day + 2, 10)));
    await isOlustur(zeynepIsi(serkan, 'klima', 'Yeni klima montajı yapılacak.',
        DateTime(simdi.year, simdi.month, simdi.day + 3, 16)));
    await ilanVer(Ilan(
      id: '',
      tur: IlanTuru.musteri,
      sahipId: zeynep.uid,
      sahipAdi: zeynep.ad,
      telefon: zeynep.telefon,
      turId: 'elektronik',
      baslik: 'Televizyon görüntü vermiyor',
      aciklama: 'Ses geliyor ama ekran siyah. Evde bakılması isteniyor.',
      ilce: 'Ataşehir',
      olusturma: simdi.subtract(const Duration(hours: 6)),
    ));
    _girisli = huseyin.uid;
    await ucretGir(_isler[id2]!, 90000, odendi: false);
    await ilanVer(Ilan(
      id: '',
      tur: IlanTuru.usta,
      sahipId: huseyin.uid,
      sahipAdi: huseyin.ad,
      telefon: huseyin.telefon,
      turId: 'klima',
      baslik: 'Klima bakımı ve gaz dolumu',
      aciklama: 'Her marka klima bakımı, temizliği ve gaz dolumu.',
      ilce: 'Ataşehir',
      fiyatKurus: 90000,
      olusturma: simdi.subtract(const Duration(days: 2)),
    ));
    _girisli = kemal.uid;
    await durumDegistir(_isler[id3]!, IsDurumu.kabul);
    _girisli = ahmet.uid;
    await ilanVer(Ilan(
      id: '',
      tur: IlanTuru.usta,
      sahipId: ahmet.uid,
      sahipAdi: ahmet.ad,
      telefon: ahmet.telefon,
      turId: 'elektrik',
      baslik: 'Elektrik arızası ve tesisat',
      aciklama: 'Sigorta atması, priz ve aydınlatma arızaları aynı gün.',
      ilce: 'Beşiktaş',
      fiyatKurus: 75000,
      olusturma: simdi.subtract(const Duration(days: 3)),
    ));
    await _ornekDefter(ahmet, simdi);
    await _ornekSohbetler(musteri, zeynep, ahmet, ustaBul('Emre Usta'), simdi);
    _girisli = null;
    _bildir();
  }

  Future<void> _ornekSohbetler(Kullanici ayse, Kullanici zeynep, Usta ahmet,
      Usta emre, DateTime simdi) async {
    Ilan ilan(String baslik) =>
        _ilanlar.values.firstWhere((i) => i.baslik == baslik);
    Future<void> yazisma(
        Ilan i,
        String ilgili,
        List<(String kim, int dakikaOnce, String metin, int teklif)>
            satirlar) async {
      _girisli = ilgili;
      final s = Sohbet.ilan(i, _ben!);
      await sohbetAc(s);
      for (final (kim, once, metin, teklif) in satirlar) {
        _mesajYaz(
            s, kim, metin, simdi.subtract(Duration(minutes: once)), teklif);
        // Yazan kişi önceki mesajları okumuştur
        _sohbetler[s.id]![s.okunduAlani(kim)] =
            simdi.subtract(Duration(minutes: once)).millisecondsSinceEpoch;
      }
    }

    await yazisma(ilan('Televizyon görüntü vermiyor'), ahmet.uid, [
      (ahmet.uid, 190, 'Merhaba Zeynep Hanım, ses normal geliyor mu?', 0),
      (zeynep.uid, 176, 'Evet ses var ama ekran tamamen siyah.', 0),
      (ahmet.uid, 171, 'Arka ışık değişimi, parça ve işçilik dahil.', 220000),
      (zeynep.uid, 34, 'Salı öğleden sonra evdeyim, uyar mı?', 0),
    ]);
    await yazisma(ilan('Elektrik arızası ve tesisat'), ayse.uid, [
      (ayse.uid, 300, 'Merhaba, üç avize taktırmak istiyorum.', 0),
      (ahmet.uid, 282, 'Merhaba, tavan beton mu?', 0),
      (ayse.uid, 280, 'Evet, beton.', 0),
      (ahmet.uid, 275, 'Üç avize, dübel ve montaj dahil.', 180000),
      (ayse.uid, 268, 'Teklifi kabul ettim.', 0),
    ]);
    final avize = _mesajlar.entries
        .expand((e) => [for (final m in e.value) (e.key, m)])
        .firstWhere((x) => x.$2.teklifKurus == 180000);
    _teklifDurumu(avize.$1, avize.$2.id, TeklifDurumu.kabul);
    await yazisma(ilan('Salon ve koridor boyanacak'), emre.uid, [
      (emre.uid, 95, 'Merhaba Ayşe Hanım, cumartesi başlayabilirim.', 0),
      (ayse.uid, 80, 'Çok iyi olur. Boya malzemesi dahil mi?', 0),
      (emre.uid, 22, 'Salon ve koridor, boya dahil. İki günde biter.', 750000),
    ]);
  }

  // Örnek ustanın son altı aylık işleri, giderleri ve notları
  Future<void> _ornekDefter(Usta u, DateTime simdi) async {
    final musteriler = <Kullanici>[];
    for (final (ad, tel, ep) in [
      ('Can Demir', '0555 000 00 15', 'can@deneme.com'),
      ('Elif Arslan', '0555 000 00 16', 'elif@deneme.com'),
      ('Murat Şahin', '0555 000 00 17', 'murat@deneme.com'),
      ('Selin Koç', '0555 000 00 18', 'selin@deneme.com'),
    ]) {
      await kayitOl(
          ad: ad,
          telefon: tel,
          eposta: ep,
          sifre: denemeSifresi,
          rol: Rol.musteri);
      musteriler.add(_ben!);
    }
    const adresler = [
      ('Kadıköy', 'Caferağa Mah. Mühürdar Cad. No: 18 D: 3'),
      ('Üsküdar', 'Altunizade Mah. Okul Sok. No: 9 D: 6'),
      ('Ataşehir', 'İçerenköy Mah. Çayır Cad. No: 41 D: 11'),
      ('Maltepe', 'Bağlarbaşı Mah. İnönü Cad. No: 27 D: 2'),
    ];

    Future<String> is_(int m, String tur, String aciklama, DateTime randevu) {
      _girisli = musteriler[m].uid;
      return isOlustur(Is(
        id: '',
        musteriId: musteriler[m].uid,
        musteriAdi: musteriler[m].ad,
        telefon: musteriler[m].telefon,
        ilce: adresler[m].$1,
        adres: adresler[m].$2,
        turId: tur,
        aciklama: aciklama,
        randevu: randevu,
        ustaId: u.uid,
        ustaAdi: u.ad,
        durum: IsDurumu.bekliyor,
        tahminEnAz: turBul(tur).enAz,
        tahminEnCok: turBul(tur).enCok,
        olusturma: randevu.isAfter(simdi)
            ? simdi.subtract(const Duration(hours: 7))
            : randevu.subtract(const Duration(days: 1)),
      ));
    }

    // (müşteri, tür, arıza, kaç ay önce, ayın günü, ücret, ödendi, puan)
    final gun = simdi.day;
    final bitenler = [
      (0, 'elektrik', 'Sigorta sürekli atıyor.', 0, gun - 2, 145000, false, 5),
      (1, 'elektronik', 'Televizyon açılmıyor.', 0, gun - 4, 180000, true, 5),
      (2, 'elektrik', 'Avize montajı.', 0, gun - 6, 95000, true, 4),
      (3, 'elektrik', 'Pano yenilenecek.', 0, gun - 9, 380000, true, 5),
      (0, 'elektrik', 'Mutfağa yeni priz hattı.', 0, gun - 12, 220000, true, 5),
      (1, 'elektrik', 'Koridor aydınlatması yanmıyor.', 1, 21, 110000, true, 5),
      (2, 'elektronik', 'Ses sistemi çalışmıyor.', 1, 14, 160000, true, 4),
      (3, 'elektrik', 'Daire tesisatı kontrolü.', 1, 6, 420000, true, 5),
      (0, 'elektrik', 'Banyo aspiratörü bağlanacak.', 2, 19, 130000, true, 5),
      (2, 'elektrik', 'Kaçak akım rölesi atıyor.', 2, 8, 260000, true, 5),
      (1, 'elektrik', 'Balkon prizi.', 3, 23, 90000, true, 4),
      (3, 'elektronik', 'Monitör tamiri.', 3, 11, 240000, true, 5),
      (0, 'elektrik', 'Salon aydınlatması.', 4, 17, 280000, true, 5),
      (2, 'elektrik', 'Zil ve diafon arızası.', 5, 12, 170000, true, 5),
    ];
    const yorumlar = {
      0: (
        'Sigorta sorununu yarım saatte buldu, ne yaptığını tek tek anlattı.',
        ['Zamanında geldi', 'İşini biliyor'],
        'Teşekkürler Can Bey, iyi günlerde kullanın.'
      ),
      1: ('Televizyonumuz ilk günkü gibi oldu.', ['Güler yüzlü'], ''),
      2: ('İş güzel oldu, biraz geç geldi.', ['Temiz çalıştı'], ''),
      3: (
        'Panoyu baştan yeniledi, etrafı da tertemiz bıraktı.',
        ['Temiz çalıştı', 'İşini biliyor', 'Uygun fiyat'],
        ''
      ),
      5: ('Hızlı ve düzgün çalıştı.', ['Zamanında geldi'], ''),
    };
    for (final (sira, (m, tur, aciklama, ay, g, ucret, odendi, puan))
        in bitenler.indexed) {
      final id = await is_(
          m, tur, aciklama, DateTime(simdi.year, simdi.month - ay, g, 11));
      _girisli = u.uid;
      await ucretGir(_isler[id]!, ucret, odendi: odendi);
      _girisli = musteriler[m].uid;
      final (metin, etiketler, yanit) =
          yorumlar[sira] ?? ('', const <String>[], '');
      await puanVer(_isler[id]!, puan, metin);
      _yorumYaz(_isler[id]!, puan, metin, etiketler,
          _isler[id]!.randevu.add(const Duration(hours: 6)), yanit);
    }
    DateTime ileri(int n, int saat) =>
        DateTime(simdi.year, simdi.month, simdi.day + n, saat);
    final onayli = [
      await is_(1, 'elektrik', 'Mutfakta iki spot yanmıyor.', ileri(1, 9)),
      await is_(3, 'elektrik', 'Kombi için ayrı hat çekilecek.', ileri(1, 17)),
      await is_(2, 'elektronik', 'Televizyon duvara asılacak.', ileri(3, 11)),
    ];
    await is_(0, 'elektrik', 'Yatak odasında priz ısınıyor.', ileri(2, 15));
    _girisli = u.uid;
    for (final id in onayli) {
      await durumDegistir(_isler[id]!, IsDurumu.kabul);
    }

    await hedefKaydet(u.uid, 1200000);
    final giderler = [
      ('malzeme', 'Kablo, buat ve klemens', 0, gun - 3, 68000),
      ('malzeme', 'Pano ve sigorta', 0, gun - 9, 124000),
      ('yakit', 'Araç yakıtı', 0, gun - 5, 85000),
      ('yemek', 'Öğle yemeği', 0, gun - 4, 24000),
      ('fatura', 'Telefon faturası', 0, gun - 11, 42000),
      ('malzeme', 'Tesisat malzemesi', 1, 5, 135000),
      ('yakit', 'Araç yakıtı', 1, 12, 78000),
      ('alet', 'Matkap ucu seti', 2, 9, 56000),
      ('malzeme', 'Kaçak akım rölesi', 2, 8, 72000),
      ('yakit', 'Araç yakıtı', 3, 15, 70000),
      ('alet', 'Ölçü aleti', 4, 10, 145000),
      ('yakit', 'Araç yakıtı', 5, 9, 65000),
    ];
    for (final (kat, aciklama, ay, g, tutar) in giderler) {
      await hareketKaydet(
          u.uid,
          Hareket(
            tur: HareketTuru.gider,
            kategoriId: kat,
            tutarKurus: tutar,
            aciklama: aciklama,
            tarih: DateTime(simdi.year, simdi.month - ay, g, 18),
          ));
    }
    await hareketKaydet(
        u.uid,
        Hareket(
          tur: HareketTuru.gelir,
          kategoriId: 'ekis',
          tutarKurus: 150000,
          aciklama: 'Komşu dükkânın tabelası',
          tarih: DateTime(simdi.year, simdi.month, gun - 7, 18),
        ));
    final notlar = [
      UstaNotu(
        baslik: 'Alınacak malzemeler',
        maddeler: const [
          NotMaddesi('2,5 mm kablo (1 top)', true),
          NotMaddesi('Kaçak akım rölesi', true),
          NotMaddesi('6 adet spot ampul'),
          NotMaddesi('Kanal ve dübel'),
        ],
        renk: 2,
        sabit: true,
        hatirlat: ileri(1, 8),
        guncelleme: simdi.subtract(const Duration(hours: 2)),
      ),
      UstaNotu(
        baslik: 'Selin Hanım',
        metin: 'Apartman girişi arkadan. Gelmeden yarım saat önce aranacak.',
        renk: 1,
        isId: onayli[1],
        guncelleme: simdi.subtract(const Duration(hours: 5)),
      ),
      UstaNotu(
        baslik: 'Fiyat notum',
        metin: 'Priz hattı metre başı 180 ₺, pano yenileme işçiliği 2.400 ₺.',
        renk: 3,
        guncelleme: simdi.subtract(const Duration(days: 1)),
      ),
      UstaNotu(
        baslik: 'Can Bey ödeme',
        metin: 'Sigorta işinin parası alınacak.',
        renk: 4,
        hatirlat: ileri(2, 10),
        guncelleme: simdi.subtract(const Duration(days: 1, hours: 3)),
      ),
      UstaNotu(
        baslik: 'Araç bakımı',
        maddeler: const [
          NotMaddesi('Yağ değişimi'),
          NotMaddesi('Lastik kontrolü'),
        ],
        guncelleme: simdi.subtract(const Duration(days: 3)),
      ),
    ];
    for (final n in notlar) {
      await notKaydet(u.uid, n);
    }
  }
}
