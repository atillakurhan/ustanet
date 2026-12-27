import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../models/sohbet.dart';
import '../models/yorum.dart';

class Oturum {
  const Oturum(this.uid, this.profil);

  final String uid;
  final Kullanici? profil;
}

class ServisHatasi implements Exception {
  const ServisHatasi(this.mesaj);

  final String mesaj;

  @override
  String toString() => mesaj;
}

abstract class Servis {
  bool get denemeModu;

  Stream<Oturum?> oturum();
  Future<void> girisYap(String eposta, String sifre);
  Future<void> kayitOl({
    required String ad,
    required String telefon,
    required String eposta,
    required String sifre,
    required Rol rol,
    List<String> uzmanliklar = const [],
  });
  Future<void> sifreSifirla(String eposta);
  Future<void> cikisYap();

  Future<bool> yoneticiVarMi();

  Stream<List<Usta>> ustalar();
  Future<Usta?> usta(String uid);
  Future<void> ustaKaydet(Usta usta);

  Stream<List<Is>> musteriIsleri(String uid);
  Stream<List<Is>> ustaIsleri(String uid);
  Stream<List<Is>> tumIsler();

  Future<Set<String>> doluUstalar(DateTime saat, Iterable<String> ustaIdleri);

  Future<String> isOlustur(Is yeni);

  Future<void> durumDegistir(Is is_, IsDurumu yeni);
  Future<void> ucretGir(Is is_, int ucretKurus, {required bool odendi});
  Future<void> odemeAlindi(Is is_, bool odendi);
  Future<void> puanVer(Is is_, int puan, String yorum,
      {List<String> etiketler = const []});
  Stream<List<Yorum>> yorumlar(String ustaId);
  Future<void> yorumYanitla(Yorum yorum, String yanit);

  Stream<List<Ilan>> ilanlar({IlanTuru? tur});
  Stream<List<Ilan>> benimIlanlarim(String uid);

  Stream<List<Ilan>> ustlendigimIlanlar(String uid);
  Future<void> ilanVer(Ilan ilan);

  Future<void> ilanUstlen(Ilan ilan, Usta usta);
  Future<void> ilanKapat(Ilan ilan);
  Future<void> ilanSil(Ilan ilan);

  Future<TurIstatistigi?> istatistik(String turId);
  Future<Map<String, TurIstatistigi>> tumIstatistikler();

  // Ustanın kendi defteri (gelir gider, notlar, aylık hedef)
  Stream<UstaDefteri> defter(String uid);
  Future<void> hedefKaydet(String uid, int hedefKurus);
  Future<void> hareketKaydet(String uid, Hareket hareket);
  Future<void> hareketSil(String uid, String id);
  Future<void> notKaydet(String uid, UstaNotu not);
  Future<void> notSil(String uid, String id);

  // Müşteri ile usta arasındaki yazışmalar
  Stream<List<Sohbet>> sohbetlerim(Kullanici ben);
  Future<void> sohbetAc(Sohbet sohbet);
  Stream<List<Mesaj>> mesajlar(String sohbetId);
  Future<void> mesajGonder(Sohbet sohbet, String uid, String metin,
      {int teklifKurus = 0});
  Future<void> teklifYanitla(Sohbet sohbet, Mesaj teklif, String uid,
      {required bool kabul});
  Future<void> sohbetOkundu(Sohbet sohbet, String uid);
}

class ServisScope extends InheritedWidget {
  const ServisScope({super.key, required this.servis, required super.child});

  final Servis servis;

  static Servis of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ServisScope>()!.servis;

  @override
  bool updateShouldNotify(ServisScope oldWidget) => servis != oldWidget.servis;
}

class UygulamaKontrol extends InheritedWidget {
  const UygulamaKontrol({
    super.key,
    required this.demoGir,
    required this.gercegeDon,
    required super.child,
  });

  final Future<void> Function(Rol rol) demoGir;

  final Future<void> Function()? gercegeDon;

  static UygulamaKontrol? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UygulamaKontrol>();

  @override
  bool updateShouldNotify(UygulamaKontrol oldWidget) =>
      gercegeDon != oldWidget.gercegeDon;
}

(double, int) puanHesapla(Iterable<Is> isler) {
  final puanlar = [
    for (final i in isler)
      if (i.puan != null) i.puan!
  ];
  if (puanlar.isEmpty) return (0, 0);
  final ort = puanlar.fold<int>(0, (a, b) => a + b) / puanlar.length;
  return ((ort * 10).round() / 10, puanlar.length);
}

// Akışı birden çok ekranın dinleyebileceği hale getirir. Sonradan dinlemeye
// başlayana (sekme değişince, sayfa kaydırılınca) son gelen veriyi hemen verir.
Stream<T> sonDegerli<T>(Stream<T> kaynak) {
  final dinleyenler = <MultiStreamController<T>>{};
  final gelen = <T>[]; // en çok bir öğe: son değer
  StreamSubscription<T>? abone;

  return Stream<T>.multi((d) {
    if (gelen.isNotEmpty) d.add(gelen.first);
    dinleyenler.add(d);
    d.onCancel = () => dinleyenler.remove(d);
    abone ??= kaynak.listen(
      (v) {
        gelen
          ..clear()
          ..add(v);
        for (final x in [...dinleyenler]) {
          x.add(v);
        }
      },
      onError: (Object e, StackTrace s) {
        for (final x in [...dinleyenler]) {
          x.addError(e, s);
        }
      },
    );
  }, isBroadcast: true);
}
