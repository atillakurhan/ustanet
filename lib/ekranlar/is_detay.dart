import 'package:flutter/material.dart';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../models/sohbet.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/para.dart';
import '../utils/tarih.dart';
import 'degerlendirme.dart';
import 'mesajlar.dart';
import 'notlar.dart';
import 'ortak.dart';

class IsDetayEkrani extends StatelessWidget {
  const IsDetayEkrani({
    super.key,
    required this.isId,
    required this.kaynak,
    required this.rol,
  });

  final String isId;

  final Stream<List<Is>> kaynak;
  final Rol rol;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Is>>(
      stream: kaynak,
      builder: (context, snap) {
        final liste = snap.data ?? const <Is>[];
        final is_ = liste.where((i) => i.id == isId).firstOrNull;
        if (is_ == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('İş')),
            body: snap.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : const BosListe(Icons.search_off, 'İş bulunamadı.'),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text('İş #${is_.no}'), actions: [
            if (rol != Rol.yonetici)
              TextButton.icon(
                onPressed: () => sohbetEkraniAc(context, Sohbet.is_(is_),
                    rol == Rol.usta ? is_.ustaId : is_.musteriId),
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Mesaj'),
              ),
            const SizedBox(width: 8),
          ]),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _ustKart(context, is_),
              if (is_.durum.acik || is_.durum == IsDurumu.tamamlandi)
                _asamalar(is_.durum),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      BilgiSatiri(
                          Icons.event, 'Randevu', randevuYaz(is_.randevu)),
                      BilgiSatiri(Icons.engineering, 'Usta', is_.ustaAdi),
                      if (rol != Rol.musteri) ...[
                        BilgiSatiri(Icons.person, 'Müşteri', is_.musteriAdi),
                        BilgiSatiri(Icons.phone, 'Telefon', is_.telefon),
                      ],
                      BilgiSatiri(Icons.location_on, 'Adres',
                          '${is_.adres}\n${is_.ilce} / İstanbul'),
                      BilgiSatiri(Icons.notes, 'Arıza', is_.aciklama),
                      BilgiSatiri(Icons.sell, 'Tahmini fiyat',
                          '${paraYaz(is_.tahminEnAz)} – ${paraYaz(is_.tahminEnCok)}'),
                      if (is_.durum == IsDurumu.tamamlandi)
                        BilgiSatiri(Icons.payments, 'Ücret',
                            '${paraYaz(is_.ucretKurus)} · ${is_.odendi ? "ödendi (elden)" : "ödenmedi"}'),
                      BilgiSatiri(
                          Icons.schedule, 'Kayıt', tarihSaatYaz(is_.olusturma)),
                    ],
                  ),
                ),
              ),
              if (is_.puan != null)
                Card(
                  child: ListTile(
                    leading:
                        const Icon(Icons.reviews, color: Color(0xFFFFB300)),
                    title: Yildizlar(is_.puan!.toDouble(), boyut: 22),
                    subtitle: is_.yorum.isEmpty ? null : Text(is_.yorum),
                  ),
                ),
              if (rol == Rol.usta) _IsNotu(is_: is_),
              if (rol == Rol.musteri &&
                  is_.durum == IsDurumu.tamamlandi &&
                  is_.puan == null)
                const KarsilamaKarti(
                    baslik: 'İş tamam!',
                    alt: 'Ustanı puanla, diğer müşterilere yardımcı ol.',
                    gorsel: 'puan'),
              const SizedBox(height: 8),
              ..._dugmeler(context, is_),
            ],
          ),
        );
      },
    );
  }

  Widget _ustKart(BuildContext context, Is is_) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: nane,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TurIkonu(is_.tur, boyut: 52),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(is_.tur.ad,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                DurumRozeti(is_.durum),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Talepten bitişe dört aşama
  Widget _asamalar(IsDurumu durum) {
    const adlar = ['Talep', 'Onay', 'Çalışıyor', 'Bitti'];
    final simdiki = switch (durum) {
      IsDurumu.bekliyor => 0,
      IsDurumu.kabul => 1,
      IsDurumu.basladi => 2,
      _ => 3,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          for (var i = 0; i < adlar.length; i++)
            Expanded(
              child: Column(children: [
                Row(children: [
                  Expanded(child: _cizgi(i > 0, i <= simdiki)),
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: i <= simdiki ? anaRenk : cizgi,
                    child: Icon(
                        i < simdiki || simdiki == 3
                            ? Icons.check
                            : Icons.circle,
                        size: i < simdiki || simdiki == 3 ? 17 : 9,
                        color: i <= simdiki ? Colors.white : soluk),
                  ),
                  Expanded(child: _cizgi(i < adlar.length - 1, i < simdiki)),
                ]),
                const SizedBox(height: 5),
                Text(adlar[i],
                    style: TextStyle(
                        fontSize: 13,
                        color: i <= simdiki ? murekkep : soluk,
                        fontWeight:
                            i == simdiki ? FontWeight.w800 : FontWeight.w600)),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _cizgi(bool goster, bool dolu) => Container(
      height: 3,
      color: !goster ? Colors.transparent : (dolu ? anaRenk : cizgi));

  List<Widget> _dugmeler(BuildContext context, Is is_) {
    final servis = ServisScope.of(context);
    final d = is_.durum;
    Widget dugme(String metin, IconData ikon, Future<void> Function() islem,
            {Color? renk, bool dolu = true}) =>
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: dolu
              ? FilledButton.icon(
                  style: renk == null
                      ? null
                      : FilledButton.styleFrom(backgroundColor: renk),
                  onPressed: () => dene(context, islem),
                  icon: Icon(ikon),
                  label: Text(metin),
                )
              : OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 52), foregroundColor: renk),
                  onPressed: () => dene(context, islem),
                  icon: Icon(ikon),
                  label: Text(metin),
                ),
        );

    final liste = <Widget>[];
    final ustaGibi = rol == Rol.usta || rol == Rol.yonetici;

    if (ustaGibi && d == IsDurumu.bekliyor) {
      liste.add(dugme('Randevuyu kabul et', Icons.check,
          () => servis.durumDegistir(is_, IsDurumu.kabul)));
      liste.add(dugme('Gelemiyorum', Icons.block, () async {
        if (await _onayla(context, 'Randevuyu reddet?',
            'Müşteri başka bir saat ya da usta seçmesi gerektiğini görecek.')) {
          await servis.durumDegistir(is_, IsDurumu.reddedildi);
        }
      }, renk: IsDurumu.reddedildi.renk, dolu: false));
    }
    if (ustaGibi && d == IsDurumu.kabul) {
      liste.add(dugme('İşe başla', Icons.play_arrow,
          () => servis.durumDegistir(is_, IsDurumu.basladi)));
    }
    if (ustaGibi && (d == IsDurumu.basladi || d == IsDurumu.kabul)) {
      liste.add(dugme('İşi bitir ve ücreti gir', Icons.task_alt, () async {
        final sonuc = await ucretSor(context, is_);
        if (sonuc != null) {
          await servis.ucretGir(is_, sonuc.$1, odendi: sonuc.$2);
        }
      }, dolu: d == IsDurumu.basladi));
    }
    if (ustaGibi && d == IsDurumu.tamamlandi && !is_.odendi) {
      liste.add(dugme('Ödemeyi elden aldım', Icons.payments,
          () => servis.odemeAlindi(is_, true)));
    }
    if (rol == Rol.musteri && d == IsDurumu.tamamlandi && is_.puan == null) {
      liste.add(dugme('Ustayı puanla', Icons.star, () async {
        final p = await puanSor(context, is_);
        if (p != null) {
          await servis.puanVer(is_, p.$1, p.$2, etiketler: p.$3);
        }
      }, renk: anaRenk));
    }
    final iptalHakki = rol == Rol.yonetici
        ? d.acik
        : (rol == Rol.musteri && d.iptalEdilebilir);
    if (iptalHakki) {
      liste.add(dugme('Randevuyu iptal et', Icons.cancel, () async {
        if (await _onayla(context, 'Randevu iptal edilsin mi?',
            'Usta bu saat için başka iş alabilecek.')) {
          await servis.durumDegistir(is_, IsDurumu.iptal);
        }
      }, renk: soluk, dolu: false));
    }
    if (rol == Rol.musteri && d == IsDurumu.reddedildi) {
      liste.add(const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Usta bu saatte gelemiyor. Ana sayfadaki "Usta çağır" ile başka bir saat seçebilirsiniz.',
          style: TextStyle(color: soluk),
        ),
      ));
    }
    return liste;
  }
}

// Ustanın bu işe özel notu. Müşteri görmez.
class _IsNotu extends StatefulWidget {
  const _IsNotu({required this.is_});

  final Is is_;

  @override
  State<_IsNotu> createState() => _IsNotuState();
}

class _IsNotuState extends State<_IsNotu> {
  late Stream<UstaDefteri> _defter;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _defter = ServisScope.of(context).defter(widget.is_.ustaId);
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.is_;
    return StreamBuilder<UstaDefteri>(
      stream: _defter,
      builder: (context, snap) {
        final not = snap.data?.isNotu(i.id);
        return Card(
          clipBehavior: Clip.antiAlias,
          color: not == null ? null : notRenkleri[not.renk],
          child: ListTile(
            leading: const IkonKutusu(Icons.edit_note),
            title: Text(not == null ? 'Bu işe not ekle' : not.baslik,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            subtitle: Text(
                not == null
                    ? 'Yalnızca siz görürsünüz.'
                    : [
                        if (not.metin.isNotEmpty) not.metin,
                        if (not.maddeler.isNotEmpty)
                          '${not.tamamlanan}/${not.maddeler.length} madde tamam',
                      ].join('\n'),
                style: const TextStyle(fontSize: 13, color: soluk)),
            trailing: const Icon(Icons.chevron_right, color: soluk),
            onTap: () => notAc(context, i.ustaId, DateTime.now(),
                eski: not, isId: i.id, baslik: i.musteriAdi),
          ),
        );
      },
    );
  }
}

Future<bool> _onayla(BuildContext context, String baslik, String metin) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(baslik),
      content: Text(metin),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Vazgeç')),
        FilledButton(
            onPressed: () => Navigator.pop(c, true), child: const Text('Evet')),
      ],
    ),
  );
  return r ?? false;
}

Future<(int, bool)?> ucretSor(BuildContext context, Is is_) {
  final kontrol = TextEditingController(text: paraGirdiMetni(is_.ucretKurus));
  var odendi = true;
  String? hata;
  return showDialog<(int, bool)>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, yenile) => AlertDialog(
        title: const Text('İşi bitir'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Tahmini aralık: ${paraYaz(is_.tahminEnAz)} – ${paraYaz(is_.tahminEnCok)}',
                style: const TextStyle(fontSize: 13, color: soluk)),
            const SizedBox(height: 12),
            TextField(
              controller: kontrol,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Toplam ücret (₺)',
                prefixIcon: const Icon(Icons.payments),
                errorText: hata,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: odendi,
              onChanged: (v) => yenile(() => odendi = v),
              title: const Text('Ödemeyi elden aldım'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () {
              final k = paraOku(kontrol.text);
              if (k == null || k <= 0) {
                yenile(() => hata = 'Geçerli bir tutar yazın');
                return;
              }
              Navigator.pop(c, (k, odendi));
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ),
  );
}
