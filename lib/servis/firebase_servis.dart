import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../models/sohbet.dart';
import '../models/yorum.dart';
import 'servis.dart';

class FirebaseServis implements Servis {
  FirebaseServis({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _kullanicilar =>
      _db.collection('kullanicilar');
  CollectionReference<Map<String, dynamic>> get _ustalar =>
      _db.collection('ustalar');
  CollectionReference<Map<String, dynamic>> get _isler =>
      _db.collection('isler');
  CollectionReference<Map<String, dynamic>> get _doluluk =>
      _db.collection('doluluk');
  CollectionReference<Map<String, dynamic>> get _ilanlar =>
      _db.collection('ilanlar');
  CollectionReference<Map<String, dynamic>> get _istatistik =>
      _db.collection('istatistik');
  DocumentReference<Map<String, dynamic>> get _yoneticiBelgesi =>
      _db.collection('ayarlar').doc('yonetici');

  @override
  bool get denemeModu => false;

  Future<T> _calistir<T>(Future<T> Function() is_) async {
    try {
      return await is_();
    } on FirebaseAuthException catch (e) {
      throw ServisHatasi(_authHatasi(e.code));
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const ServisHatasi('Bu işlem için yetkiniz yok.');
      }
      if (e.code == 'unavailable') {
        throw const ServisHatasi('İnternet bağlantısı yok gibi görünüyor.');
      }
      throw ServisHatasi('Bir hata oluştu (${e.code}).');
    }
  }

  String _authHatasi(String kod) => switch (kod) {
        'invalid-email' => 'E-posta adresi geçersiz.',
        'user-disabled' => 'Bu hesap kapatılmış.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'E-posta ya da şifre hatalı.',
        'email-already-in-use' => 'Bu e-posta ile zaten bir hesap var.',
        'weak-password' => 'Şifre en az 6 karakter olmalı.',
        'too-many-requests' =>
          'Çok fazla deneme yapıldı. Biraz sonra tekrar deneyin.',
        'network-request-failed' => 'İnternet bağlantısı yok gibi görünüyor.',
        _ when kod.startsWith('api-key-not-valid') =>
          'Firebase anahtarı geçersiz. lib/firebase_ayarlari.dart dosyasındaki anahtarı kontrol edin.',
        _ => 'Giriş yapılamadı ($kod).',
      };

  @override
  Stream<Oturum?> oturum() {
    late StreamController<Oturum?> c;
    StreamSubscription<User?>? authAbone;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? profilAbone;

    c = StreamController<Oturum?>(
      onListen: () {
        authAbone = _auth.authStateChanges().listen((user) {
          profilAbone?.cancel();
          profilAbone = null;
          if (user == null) {
            c.add(null);
            return;
          }
          c.add(Oturum(user.uid, null));
          profilAbone = _kullanicilar.doc(user.uid).snapshots().listen(
            (s) {
              final d = s.data();
              c.add(Oturum(
                  user.uid, d == null ? null : Kullanici.fromMap(user.uid, d)));
            },
            onError: (Object _) => c.add(Oturum(user.uid, null)),
          );
        });
      },
      onCancel: () async {
        await profilAbone?.cancel();
        await authAbone?.cancel();
      },
    );
    return c.stream;
  }

  @override
  Future<void> girisYap(String eposta, String sifre) => _calistir(() =>
      _auth.signInWithEmailAndPassword(email: eposta.trim(), password: sifre));

  @override
  Future<void> kayitOl({
    required String ad,
    required String telefon,
    required String eposta,
    required String sifre,
    required Rol rol,
    List<String> uzmanliklar = const [],
  }) =>
      _calistir(() async {
        if (rol == Rol.yonetici) {
          throw const ServisHatasi(
              'Yönetici hesabı uygulamadan açılamaz. Normal kaydolun, yönetici yetkisi Firebase konsolundan verilir.');
        }
        final kimlik = await _auth.createUserWithEmailAndPassword(
            email: eposta.trim(), password: sifre);
        final uid = kimlik.user!.uid;
        final profil = Kullanici(
          uid: uid,
          ad: ad.trim(),
          telefon: telefon.trim(),
          eposta: eposta.trim().toLowerCase(),
          rol: rol,
        );
        final batch = _db.batch();
        batch.set(_kullanicilar.doc(uid), profil.toMap());
        if (rol == Rol.usta) {
          batch.set(
            _ustalar.doc(uid),
            Usta(
              uid: uid,
              ad: profil.ad,
              telefon: profil.telefon,
              uzmanliklar: uzmanliklar,
            ).toMap(),
          );
        }
        try {
          await batch.commit();
        } catch (_) {
          await kimlik.user!.delete();
          rethrow;
        }
      });

  @override
  Future<void> sifreSifirla(String eposta) =>
      _calistir(() => _auth.sendPasswordResetEmail(email: eposta.trim()));

  @override
  Future<void> cikisYap() => _auth.signOut();

  @override
  Future<bool> yoneticiVarMi() =>
      _calistir(() async => (await _yoneticiBelgesi.get()).exists);

  @override
  Stream<List<Usta>> ustalar() => _ustalar.snapshots().map((s) {
        final l = [for (final d in s.docs) Usta.fromMap(d.id, d.data())];
        l.sort((a, b) => a.ad.compareTo(b.ad));
        return l;
      });

  @override
  Future<Usta?> usta(String uid) => _calistir(() async {
        final d = await _ustalar.doc(uid).get();
        final m = d.data();
        return m == null ? null : Usta.fromMap(uid, m);
      });

  @override
  Future<void> ustaKaydet(Usta usta) =>
      _calistir(() => _ustalar.doc(usta.uid).set(usta.toMap()));

  List<Is> _isListesi(QuerySnapshot<Map<String, dynamic>> s) {
    final l = [for (final d in s.docs) Is.fromMap(d.id, d.data())];
    l.sort((a, b) => b.randevu.compareTo(a.randevu));
    return l;
  }

  @override
  Stream<List<Is>> musteriIsleri(String uid) =>
      _isler.where('musteriId', isEqualTo: uid).snapshots().map(_isListesi);

  @override
  Stream<List<Is>> ustaIsleri(String uid) =>
      _isler.where('ustaId', isEqualTo: uid).snapshots().map(_isListesi);

  @override
  Stream<List<Is>> tumIsler() => _isler.snapshots().map(_isListesi);

  @override
  Future<Set<String>> doluUstalar(DateTime saat, Iterable<String> ustaIdleri) =>
      _calistir(() async {
        final s = slotAnahtar(saat);
        final sonuc = await Future.wait([
          for (final id in ustaIdleri) _doluluk.doc('${id}_$s').get(),
        ]);
        return {
          for (final d in sonuc)
            if (d.exists) (d.data()!['ustaId'] as String),
        };
      });

  @override
  Future<String> isOlustur(Is yeni) => _calistir(() async {
        final isRef = _isler.doc();
        final kilitRef = _doluluk.doc('${yeni.ustaId}_${yeni.slotAnahtari}');
        try {
          await _db.runTransaction((tx) async {
            final kilit = await tx.get(kilitRef);
            if (kilit.exists) {
              throw const ServisHatasi(
                  'Bu saat az önce doldu. Lütfen başka bir saat seçin.');
            }
            tx.set(kilitRef, {
              'ustaId': yeni.ustaId,
              'musteriId': yeni.musteriId,
              'isId': isRef.id,
              'saat': yeni.slotAnahtari,
            });
            tx.set(isRef, yeni.copyWith(durum: IsDurumu.bekliyor).toMap());
          });
        } on FirebaseException catch (e) {
          if (e.code == 'permission-denied') {
            throw const ServisHatasi(
                'Bu saat az önce doldu. Lütfen başka bir saat seçin.');
          }
          rethrow;
        }
        return isRef.id;
      });

  Future<void> _kilidiAc(Is is_) async {
    try {
      await _doluluk.doc('${is_.ustaId}_${is_.slotAnahtari}').delete();
    } on FirebaseException catch (_) {}
  }

  @override
  Future<void> durumDegistir(Is is_, IsDurumu yeni) => _calistir(() async {
        await _isler.doc(is_.id).update({'durum': yeni.name});
        if (!yeni.acik) await _kilidiAc(is_);
      });

  @override
  Future<void> ucretGir(Is is_, int ucretKurus, {required bool odendi}) =>
      _calistir(() async {
        final ilkKez = is_.durum != IsDurumu.tamamlandi;
        final batch = _db.batch();
        batch.update(_isler.doc(is_.id), {
          'durum': IsDurumu.tamamlandi.name,
          'ucretKurus': ucretKurus,
          'odendi': odendi,
        });
        if (ilkKez && ucretKurus > 0) {
          batch.set(
            _istatistik.doc(is_.turId),
            {
              'adet': FieldValue.increment(1),
              'toplamKurus': FieldValue.increment(ucretKurus),
            },
            SetOptions(merge: true),
          );
        }
        await batch.commit();
        await _kilidiAc(is_);
      });

  @override
  Future<void> odemeAlindi(Is is_, bool odendi) =>
      _calistir(() => _isler.doc(is_.id).update({'odendi': odendi}));

  CollectionReference<Map<String, dynamic>> get _yorumlar =>
      _db.collection('yorumlar');

  @override
  Future<void> puanVer(Is is_, int puan, String yorum,
          {List<String> etiketler = const []}) =>
      _calistir(() async {
        await _isler.doc(is_.id).update({'puan': puan, 'yorum': yorum.trim()});
        // Puan işe yazıldı; herkese açık yorum yazılamasa da puan kaybolmaz
        try {
          await _yorumlar.doc(is_.id).set(Yorum(
                id: is_.id,
                ustaId: is_.ustaId,
                musteriId: is_.musteriId,
                musteriAdi: kisaAd(is_.musteriAdi),
                turId: is_.turId,
                puan: puan,
                zaman: DateTime.now(),
                metin: yorum.trim(),
                etiketler: etiketler,
              ).toMap());
        } on FirebaseException catch (_) {}
      });

  @override
  Stream<List<Yorum>> yorumlar(String ustaId) =>
      _yorumlar.where('ustaId', isEqualTo: ustaId).snapshots().map((s) => [
            for (final d in s.docs) Yorum.fromMap(d.id, d.data())
          ]..sort((a, b) => b.zaman.compareTo(a.zaman)));

  @override
  Future<void> yorumYanitla(Yorum yorum, String yanit) =>
      _calistir(() => _yorumlar.doc(yorum.id).update({'yanit': yanit.trim()}));

  List<Ilan> _ilanListesi(QuerySnapshot<Map<String, dynamic>> s) =>
      ilanSirala([for (final d in s.docs) Ilan.fromMap(d.id, d.data())]);

  @override
  Stream<List<Ilan>> ilanlar({IlanTuru? tur}) =>
      (tur == null ? _ilanlar : _ilanlar.where('tur', isEqualTo: tur.name))
          .snapshots()
          .map(_ilanListesi);

  @override
  Stream<List<Ilan>> benimIlanlarim(String uid) =>
      _ilanlar.where('sahipId', isEqualTo: uid).snapshots().map(_ilanListesi);

  @override
  Stream<List<Ilan>> ustlendigimIlanlar(String uid) => _ilanlar
      .where('ustlenenId', isEqualTo: uid)
      .snapshots()
      .map(_ilanListesi);

  @override
  Future<void> ilanVer(Ilan ilan) => _calistir(() => _ilanlar.add(ilan
      .copyWith(
          acik: true, ustlenenId: '', ustlenenAdi: '', ustlenenTelefon: '')
      .toMap()));

  @override
  Future<void> ilanUstlen(Ilan ilan, Usta usta) => _calistir(() async {
        final ref = _ilanlar.doc(ilan.id);
        await _db.runTransaction((tx) async {
          final d = await tx.get(ref);
          if (!d.exists || d.data()!['acik'] != true) {
            throw const ServisHatasi('Bu ilan artık açık değil.');
          }
          tx.update(ref, {
            'acik': false,
            'ustlenenId': usta.uid,
            'ustlenenAdi': usta.ad,
            'ustlenenTelefon': usta.telefon,
          });
        });
      });

  @override
  Future<void> ilanKapat(Ilan ilan) =>
      _calistir(() => _ilanlar.doc(ilan.id).update({'acik': false}));

  @override
  Future<void> ilanSil(Ilan ilan) =>
      _calistir(() => _ilanlar.doc(ilan.id).delete());

  @override
  Future<TurIstatistigi?> istatistik(String turId) => _calistir(() async {
        final d = (await _istatistik.doc(turId).get()).data();
        if (d == null) return null;
        return TurIstatistigi(
          adet: (d['adet'] as num? ?? 0).toInt(),
          toplamKurus: (d['toplamKurus'] as num? ?? 0).toInt(),
        );
      });

  @override
  Future<Map<String, TurIstatistigi>> tumIstatistikler() => _calistir(() async {
        final s = await _istatistik.get();
        return {
          for (final d in s.docs)
            d.id: TurIstatistigi(
              adet: (d.data()['adet'] as num? ?? 0).toInt(),
              toplamKurus: (d.data()['toplamKurus'] as num? ?? 0).toInt(),
            ),
        };
      });

  // Defter, ustanın kendi kullanıcı belgesinde durur: kurallara göre bu belgeyi
  // yalnızca kendisi yazabilir. Her kayıt ayrı alan olarak güncellenir.
  @override
  Stream<UstaDefteri> defter(String uid) => _kullanicilar
      .doc(uid)
      .snapshots()
      .map((d) => UstaDefteri.fromMap(d.data() ?? const {}));

  Future<void> _alanYaz(String uid, String alan, Object? deger) =>
      _calistir(() => _kullanicilar.doc(uid).update({alan: deger}));

  String _kimlik(String id) => id.isEmpty ? _kullanicilar.doc().id : id;

  @override
  Future<void> hedefKaydet(String uid, int hedefKurus) =>
      _alanYaz(uid, 'hedefKurus', hedefKurus);

  @override
  Future<void> hareketKaydet(String uid, Hareket hareket) =>
      _alanYaz(uid, 'hareketler.${_kimlik(hareket.id)}', hareket.toMap());

  @override
  Future<void> hareketSil(String uid, String id) =>
      _alanYaz(uid, 'hareketler.$id', FieldValue.delete());

  @override
  Future<void> notKaydet(String uid, UstaNotu not) =>
      _alanYaz(uid, 'notlar.${_kimlik(not.id)}', not.toMap());

  @override
  Future<void> notSil(String uid, String id) =>
      _alanYaz(uid, 'notlar.$id', FieldValue.delete());

  CollectionReference<Map<String, dynamic>> get _sohbetler =>
      _db.collection('sohbetler');

  @override
  Stream<List<Sohbet>> sohbetlerim(Kullanici ben) => _sohbetler
      .where(ben.rol == Rol.usta ? 'ustaId' : 'musteriId', isEqualTo: ben.uid)
      .snapshots()
      .map((s) => sohbetSirala(
          [for (final d in s.docs) Sohbet.fromMap(d.id, d.data())]));

  @override
  Future<void> sohbetAc(Sohbet sohbet) => _calistir(() async {
        final ref = _sohbetler.doc(sohbet.id);
        if (!(await ref.get()).exists) await ref.set(sohbet.toMap());
      });

  @override
  Stream<List<Mesaj>> mesajlar(String sohbetId) => _sohbetler
      .doc(sohbetId)
      .collection('mesajlar')
      .orderBy('zaman')
      .limitToLast(200)
      .snapshots()
      .map((s) => [for (final d in s.docs) Mesaj.fromMap(d.id, d.data())]);

  @override
  Future<void> mesajGonder(Sohbet sohbet, String uid, String metin,
          {int teklifKurus = 0}) =>
      _calistir(() async {
        final m = Mesaj(
            gonderen: uid,
            metin: metin,
            zaman: DateTime.now(),
            teklifKurus: teklifKurus);
        final ref = _sohbetler.doc(sohbet.id);
        final batch = _db.batch()
          ..set(ref.collection('mesajlar').doc(), m.toMap())
          ..update(ref, {
            'sonMesaj': teklifKurus > 0 ? 'Fiyat teklifi gönderdi' : metin,
            'sonGonderen': uid,
            'sonZaman': m.zaman.millisecondsSinceEpoch,
          });
        await batch.commit();
      });

  @override
  Future<void> teklifYanitla(Sohbet sohbet, Mesaj teklif, String uid,
          {required bool kabul}) =>
      _calistir(() async {
        await _sohbetler
            .doc(sohbet.id)
            .collection('mesajlar')
            .doc(teklif.id)
            .update({
          'teklifDurumu': (kabul ? TeklifDurumu.kabul : TeklifDurumu.ret).name,
        });
        await mesajGonder(
            sohbet, uid, kabul ? 'Teklifi kabul ettim.' : 'Teklif uymadı.');
      });

  @override
  Future<void> sohbetOkundu(Sohbet sohbet, String uid) =>
      _calistir(() => _sohbetler.doc(sohbet.id).update({
            sohbet.okunduAlani(uid): DateTime.now().millisecondsSinceEpoch,
          }));
}
