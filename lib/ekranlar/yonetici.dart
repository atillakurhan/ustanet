import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/para.dart';
import 'ilanlar.dart';
import 'is_detay.dart';
import 'ortak.dart';
import 'usta.dart';

class YoneticiAnaEkrani extends StatefulWidget {
  const YoneticiAnaEkrani({super.key, required this.ben});

  final Kullanici ben;

  @override
  State<YoneticiAnaEkrani> createState() => _YoneticiAnaEkraniState();
}

class _YoneticiAnaEkraniState extends State<YoneticiAnaEkrani> {
  late Stream<List<Is>> _isler;
  late Stream<List<Usta>> _ustalar;
  late Stream<List<Ilan>> _ilanlar;
  int _sekme = 0;
  IsDurumu? _filtre;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = ServisScope.of(context);
    _isler = sonDegerli(s.tumIsler());
    _ustalar = sonDegerli(s.ustalar());
    _ilanlar = sonDegerli(s.ilanlar());
  }

  Widget _ilanListesi() {
    return StreamBuilder<List<Ilan>>(
      stream: _ilanlar,
      builder: (context, snap) {
        if (snap.hasError) {
          return BosListe(Icons.cloud_off, 'Yüklenemedi: ${snap.error}');
        }
        final l = snap.data;
        if (l == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (l.isEmpty) {
          return const BosListe(Icons.campaign, 'Henüz ilan yok.');
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            for (final i in l)
              IlanKarti(
                ilan: i,
                telefonGoster: true,
                altBilgi: Text(
                  i.tur == IlanTuru.musteri
                      ? (i.ustlenildi
                          ? 'Müşteri ilanı · ${i.ustlenenAdi} üstlendi'
                          : 'Müşteri ilanı')
                      : 'Usta hizmet ilanı',
                  style: const TextStyle(fontSize: 13, color: soluk),
                ),
                eylemler: sahipEylemleri(context, i),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final servis = ServisScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yönetim'),
        actions: [
          IconButton(
              tooltip: 'Çıkış',
              onPressed: servis.cikisYap,
              icon: const Icon(Icons.logout)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _sekme,
        onDestinationSelected: (i) => setState(() => _sekme = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Özet'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'İşler'),
          NavigationDestination(
              icon: Icon(Icons.engineering), label: 'Ustalar'),
          NavigationDestination(icon: Icon(Icons.campaign), label: 'İlanlar'),
        ],
      ),
      body: switch (_sekme) {
        0 => _ozet(),
        1 => _isListesi(),
        2 => _ustaListesi(),
        _ => _ilanListesi(),
      },
    );
  }

  Widget _ozet() {
    return StreamBuilder<List<Is>>(
      stream: _isler,
      builder: (context, snap) {
        if (snap.hasError) {
          return BosListe(Icons.cloud_off, 'Yüklenemedi: ${snap.error}');
        }
        final isler = snap.data;
        if (isler == null) {
          return const Center(child: CircularProgressIndicator());
        }
        int say(IsDurumu d) => isler.where((i) => i.durum == d).length;
        final biten = isler.where((i) => i.durum == IsDurumu.tamamlandi);
        final ciro = biten.fold<int>(0, (t, i) => t + i.ucretKurus);
        final alinmamis = biten
            .where((i) => !i.odendi)
            .fold<int>(0, (t, i) => t + i.ucretKurus);
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            KarsilamaKarti(
              baslik: 'Merhaba ${widget.ben.ad.split(' ').first}',
              alt: 'Sistemde ${isler.length} iş kaydı var.',
              gorsel: 'takvim',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(children: [
                Row(children: [
                  SayiKutusu('Onay bekliyor', '${say(IsDurumu.bekliyor)}',
                      IsDurumu.bekliyor.renk),
                  SayiKutusu(
                      'Randevulu',
                      '${say(IsDurumu.kabul) + say(IsDurumu.basladi)}',
                      IsDurumu.kabul.renk),
                  SayiKutusu('Tamamlanan', '${say(IsDurumu.tamamlandi)}',
                      IsDurumu.tamamlandi.renk),
                ]),
                Row(children: [
                  SayiKutusu('Toplam ücret', paraYaz(ciro), anaRenk),
                  SayiKutusu('Alınmamış ödeme', paraYaz(alinmamis),
                      IsDurumu.reddedildi.renk),
                ]),
              ]),
            ),
            const BolumBasligi('Arıza türüne göre ortalama ücret'),
            Kutu(children: [
              for (final t in arizaTurleri)
                _turSatiri(t, biten.where((i) => i.turId == t.id)),
            ]),
          ],
        );
      },
    );
  }

  Widget _turSatiri(ArizaTuru t, Iterable<Is> biten) {
    final adet = biten.length;
    final ort = adet == 0
        ? 0
        : (biten.fold<int>(0, (a, i) => a + i.ucretKurus) / adet / 100)
                .round() *
            100;
    return ListTile(
      leading: TurIkonu(t, boyut: 38),
      title: Text(t.ad,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      subtitle: Text(
          adet == 0
              ? 'Henüz iş yok · tablo: ${paraYaz(t.enAz)} – ${paraYaz(t.enCok)}'
              : '$adet iş',
          style: const TextStyle(fontSize: 12.5, color: soluk)),
      trailing: Text(adet == 0 ? '' : paraYaz(ort),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
    );
  }

  Widget _isListesi() {
    return StreamBuilder<List<Is>>(
      stream: _isler,
      builder: (context, snap) {
        final tum = snap.data;
        if (tum == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final liste = _filtre == null
            ? tum
            : tum.where((i) => i.durum == _filtre).toList();
        return Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('Tümü (${tum.length})'),
                      selected: _filtre == null,
                      onSelected: (_) => setState(() => _filtre = null),
                    ),
                  ),
                  for (final d in IsDurumu.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        avatar: Icon(d.ikon, size: 16, color: d.renk),
                        label: Text(d.ad),
                        selected: _filtre == d,
                        onSelected: (_) => setState(() => _filtre = d),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: liste.isEmpty
                  ? const BosListe(Icons.inbox, 'Bu durumda iş yok.')
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        for (final i in liste)
                          IsKarti(
                            is_: i,
                            altBaslik:
                                '${i.musteriAdi} · ${i.ustaAdi} · ${i.ilce}',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => IsDetayEkrani(
                                    isId: i.id,
                                    kaynak: _isler,
                                    rol: Rol.yonetici),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _ustaListesi() {
    return StreamBuilder<List<Usta>>(
      stream: _ustalar,
      builder: (context, snap) {
        final ustalar = snap.data;
        if (ustalar == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (ustalar.isEmpty) {
          return const BosListe(Icons.engineering,
              'Henüz usta yok.\nUstalarınız uygulamadan "Usta" olarak kayıt olur, siz buradan onaylarsınız.');
        }
        final sirali = [...ustalar]
          ..sort((a, b) => a.onayli == b.onayli ? 0 : (a.onayli ? 1 : -1));
        return ListView(
          padding: const EdgeInsets.only(bottom: 24, top: 8),
          children: [
            for (final u in sirali)
              Card(
                child: ListTile(
                  leading: UstaRozeti(u.ad, boyut: 46),
                  title: Text(u.ad,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    '${u.uzmanliklar.map((id) => turBul(id).ad).join(', ')}\n'
                    '${u.telefon}${u.aktif ? '' : ' · iş almıyor'}',
                    style: const TextStyle(fontSize: 12.5, color: soluk),
                  ),
                  isThreeLine: true,
                  trailing: u.onayli
                      ? (u.puanSayisi == 0
                          ? null
                          : Yildizlar(u.puan, boyut: 14))
                      : FilledButton(
                          onPressed: () => dene(
                              context,
                              () => ServisScope.of(context)
                                  .ustaKaydet(u.copyWith(onayli: true))),
                          child: const Text('Onayla'),
                        ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            UstaProfilEkrani(usta: u, yonetici: true)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
