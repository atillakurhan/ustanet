# UstaNet

Evde bir şey bozulduğunda usta bulmayı kolaylaştıran mobil uygulama. Müşteri arızanın türünü seçiyor, ortalama fiyatı baştan görüyor, gün ve saat belirliyor. Usta da randevularını, bütçesini ve notlarını aynı yerden yürütüyor.

**Dene:** [atillakurhan.com/ustanet](https://atillakurhan.com/ustanet) · Hesap açmaya gerek yok, giriş ekranında aşağı inip müşteri, usta ya da yönetici olarak girebilirsin.

![UstaNet ekranları](docs/kapak.jpg)

## Neden yaptım?

Usta ararken iki şey hep belirsiz: işin ne tutacağı ve ustanın ne zaman geleceği. Usta tarafında da randevular, alacaklar ve masraflar çoğu zaman kâğıtta ya da akılda duruyor. İki tarafı aynı uygulamada buluşturmak istedim.

## Neler var?

**Müşteri**
- Sekiz arıza türü, ortalama fiyat ve randevu
- İlan verip teklif alma, teklifi sohbette kabul ya da reddetme
- Randevunun hangi aşamada olduğunu izleme
- Yıldız, etiket ve yorumla değerlendirme

**Usta**
- Ayın kazancını, sıradaki işi ve yeni talepleri gösteren panel
- Gelir gider kaydı, aylık hedef, bekleyen ödemeler ve altı aylık grafik
- Yapılacak listeli ve hatırlatmalı notlar, işe özel not
- İlanlara teklif verme, müşteriyle yazışma, yorumlara yanıt

**Yönetici**
- Usta onayı, bütün işler, ilanlar ve tür başına ortalama ücret

| Ana sayfa | Usta paneli | Bütçe | Teklif |
|---|---|---|---|
| ![](docs/ekranlar/ana-sayfa.webp) | ![](docs/ekranlar/usta-paneli.webp) | ![](docs/ekranlar/butce.webp) | ![](docs/ekranlar/teklif-ve-mesaj.webp) |

Ekranlardaki kişiler, fiyatlar ve yorumlar örnek kayıtlardır.

## Nasıl çalışıyor?

- **Fiyat:** Her tür için hazır bir aralık var. Bir türde üç iş tamamlanınca uygulama gerçek ücretlerin ortalamasına geçiyor.
- **Usta önerisi:** O işe bakan, onaylı ve o saatte boş olan ustalar puana göre sıralanıyor.
- **Çift randevu:** Her usta ve saat için `doluluk` koleksiyonunda tek belge açılıyor. Aynı saate ikinci randevuyu veritabanı reddediyor.
- **Yetki:** Kimin neyi görüp değiştirebileceği `firestore.rules` içinde. Usta kendini onaylayamıyor, yorumu yalnızca işi yaptıran müşteri yazabiliyor.

## Klasörler

```
lib/
  ekranlar/   giriş, müşteri, usta, yönetici, bütçe, notlar, mesajlar
  models/     iş, usta, ilan, defter, sohbet, yorum
  servis/     Firebase ve deneme modu (bellek) için ortak arayüz
  utils/      para ve tarih biçimleri
test/         model ve ekran testleri
```

`Servis` arayüzünün iki karşılığı var: `FirebaseServis` gerçek veritabanını, `BellekServis` örnek kayıtları kullanıyor. Deneme girişleri ve testler ikincisiyle çalışıyor.

## Çalıştırma

```
flutter pub get
flutter run -d chrome
```

Bu haliyle uygulama deneme modunda açılır. Kendi Firebase projenle çalıştırmak için `lib/firebase_ayarlari.dart` içindeki proje bilgilerini değiştir, `firestore.rules` dosyasını yayınla ve anahtarı derlerken ver:

```
flutter run -d chrome --dart-define=FIREBASE_API_KEY=anahtarin
```

Testler: `flutter test`

## Sırada ne var?

- Yeni talep ve mesaj için telefon bildirimi
- Arızanın fotoğrafını ekleme
- Ustaları ilçeye göre eşleştirme

## İletişim

Atilla Kurhan · [atillakurhan.com](https://atillakurhan.com)

Yazı tipi Plus Jakarta Sans, SIL Open Font License ile kullanılıyor (`assets/yazi/OFL.txt`).
