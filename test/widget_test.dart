import 'package:ariza_takip/ekranlar/musteri.dart';
import 'package:ariza_takip/main.dart';
import 'package:ariza_takip/models/modeller.dart';
import 'package:ariza_takip/servis/bellek_servis.dart';
import 'package:ariza_takip/servis/servis.dart';
import 'package:ariza_takip/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final simdi = DateTime(2026, 12, 18, 12, 30);

Future<BellekServis> hazirla(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await initializeDateFormatting('tr_TR');
  final s = BellekServis(saat: () => simdi);
  await s.denemeVerisiYukle();
  return s;
}

void main() {
  testWidgets('deneme modunda müşteri girişi ve rol ekranları', (tester) async {
    final s = await hazirla(tester);
    await tester.pumpWidget(UstaCagirUygulamasi(servis: s));
    await tester.pumpAndSettle();
    Future<void> gir(String metin) async {
      await tester.scrollUntilVisible(find.text(metin), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(metin));
    }

    await gir('Müşteri olarak gir');
    await tester.pumpAndSettle();
    expect(find.text('Yaklaşan randevu'), findsOneWidget);
    expect(find.text('Usta çağır'), findsOneWidget);
    expect(find.text('Su tesisatı'), findsWidgets);

    await tester.tap(find.byTooltip('Çıkış'));
    await tester.pumpAndSettle();
    await gir('Usta olarak gir');
    await tester.pumpAndSettle();
    expect(find.text('Usta paneli'), findsOneWidget);
    expect(find.text('Sıradaki iş'), findsOneWidget);
    for (final (sekme, metin) in [
      ('İşler', 'Yeni (2)'),
      ('Bütçe', 'Son 6 ay'),
      ('Notlar', 'Alınacak malzemeler'),
      ('İlanlar', 'Üstlendiğim'),
    ]) {
      await tester.tap(find.text(sekme));
      await tester.pumpAndSettle();
      expect(find.text(metin), findsOneWidget);
    }

    await tester.tap(find.byTooltip('Çıkış'));
    await tester.pumpAndSettle();
    await gir('Usta olarak gir');
    await tester.pumpAndSettle();
    await tester.tap(find.text('İlanlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teklif ver').last); // Ayşe, boya ilanı
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Teklif tutarı (₺)'), '7000');
    await tester.tap(find.text('Teklifi gönder'));
    await tester.pumpAndSettle();
    expect(find.text('₺7.000'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zeynep Kaya'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Salı 15:00 uygun.');
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Salı 15:00 uygun.'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Çıkış'));
    await tester.pumpAndSettle();
    await gir('Yönetici olarak gir');
    await tester.pumpAndSettle();
    expect(find.text('Yönetim'), findsOneWidget);
    expect(find.text('Onay bekliyor'), findsOneWidget);
  });

  testWidgets('müşteri yeni talep açar: fiyat, saat ve önerilen usta',
      (tester) async {
    final s = await hazirla(tester);
    await s.girisYap('musteri@deneme.com', BellekServis.denemeSifresi);
    final ben = (await s.oturum().first)!.profil!;

    await tester.pumpWidget(ServisScope(
      servis: s,
      child: MaterialApp(
        theme: uygulamaTemasi(),
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.push(
                    c,
                    MaterialPageRoute(
                        builder: (_) => YeniTalepEkrani(
                            ben: ben, ilkTur: 'kombi', simdi: simdi))),
                child: const Text('aç'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();

    expect(find.text('Ortalama fiyat'), findsOneWidget);
    expect(find.text('₺2.850'), findsOneWidget); // (1200+4500)/2

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Arızayı kısaca anlatın'),
        'Kombi su akıtıyor');
    await tester.tap(find.text('İlçe (İstanbul)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beşiktaş').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Açık adres'),
        'Barbaros Bulvarı No 5');

    final liste = find.byType(Scrollable).first;
    await tester.dragUntilVisible(
        find.text('15:00–17:00'), liste, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15:00–17:00'));
    await tester.pumpAndSettle();

    // Kombiye bakan en yüksek puanlı usta (Mehmet 5.0) önerilir.
    await tester.dragUntilVisible(
        find.text('Mehmet Usta ile randevu al'), liste, const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(find.text('Mehmet Usta'), findsOneWidget);
    await tester.tap(find.text('Mehmet Usta ile randevu al'));
    await tester.pumpAndSettle();

    final isler = await s.musteriIsleri(ben.uid).first;
    final yeni = isler.firstWhere((i) => i.turId == 'kombi');
    expect(yeni.ustaAdi, 'Mehmet Usta');
    expect(yeni.ilce, 'Beşiktaş');
    expect(yeni.randevu, DateTime(2026, 12, 18, 15));
    expect(yeni.durum, IsDurumu.bekliyor);
  });
}
