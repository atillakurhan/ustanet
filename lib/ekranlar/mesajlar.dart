import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../models/sohbet.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/para.dart';
import '../utils/tarih.dart';
import 'musteri.dart';
import 'ortak.dart';

void sohbetEkraniAc(BuildContext context, Sohbet sohbet, String uid) =>
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SohbetEkrani(sohbet: sohbet, uid: uid)),
    );

// Ustanın fiyat teklifi: tutar ve neyin dahil olduğu sorulur, gönderilince
// sohbet açılır.
Future<void> teklifVer(BuildContext context, Sohbet sohbet, String uid,
    {bool sohbetiAc = true}) async {
  final sonuc = await _teklifSor(context, sohbet.konu);
  if (sonuc == null || !context.mounted) return;
  final servis = ServisScope.of(context);
  final ok = await dene(context, () async {
    await servis.sohbetAc(sohbet);
    await servis.mesajGonder(sohbet, uid, sonuc.$2, teklifKurus: sonuc.$1);
  });
  if (ok && sohbetiAc && context.mounted) {
    sohbetEkraniAc(context, sohbet, uid);
  }
}

// Müşteri usta ilanından teklif ister, istek ilk mesaj olarak gider
Future<void> teklifIste(BuildContext context, Sohbet sohbet, String uid) async {
  final metin = await _istekSor(context, sohbet);
  if (metin == null || !context.mounted) return;
  final servis = ServisScope.of(context);
  final ok = await dene(context, () async {
    await servis.sohbetAc(sohbet);
    await servis.mesajGonder(sohbet, uid, metin);
  });
  if (ok && context.mounted) sohbetEkraniAc(context, sohbet, uid);
}

Widget _altPencere(
        BuildContext c, String baslik, String alt, List<Widget> alanlar) =>
    SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(baslik,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(alt, style: const TextStyle(fontSize: 13, color: soluk)),
            const SizedBox(height: 16),
            ...alanlar,
          ],
        ),
      ),
    );

Future<(int, String)?> _teklifSor(BuildContext context, String konu) {
  final tutar = TextEditingController();
  final aciklama = TextEditingController();
  String? hata;
  return showModalBottomSheet<(int, String)>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (c) => StatefulBuilder(
      builder: (c, yenile) => _altPencere(c, 'Teklif ver', konu, [
        TextField(
          controller: tutar,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          decoration: InputDecoration(
              labelText: 'Teklif tutarı (₺)',
              prefixIcon: const Icon(Icons.payments),
              errorText: hata),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: aciklama,
          minLines: 2,
          maxLines: 4,
          maxLength: mesajEnUzun,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
              labelText: 'Neler dahil, ne zaman biter?', counterText: ''),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () {
            final k = paraOku(tutar.text);
            if (k == null || k <= 0) {
              yenile(() => hata = 'Geçerli bir tutar yazın');
              return;
            }
            final a = aciklama.text.trim();
            Navigator.pop(c, (k, a.isEmpty ? 'Fiyat teklifim' : a));
          },
          icon: const Icon(Icons.send, size: 18),
          label: const Text('Teklifi gönder'),
        ),
      ]),
    ),
  );
}

Future<String?> _istekSor(BuildContext context, Sohbet sohbet) {
  final metin = TextEditingController();
  String? hata;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (c) => StatefulBuilder(
      builder: (c, yenile) =>
          _altPencere(c, 'Teklif al', '${sohbet.ustaAdi} · ${sohbet.konu}', [
        TextField(
          controller: metin,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: mesajEnUzun,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
              labelText: 'Ne yapılacak?',
              hintText: 'Örneğin: Üç odaya avize takılacak.',
              counterText: '',
              alignLabelWithHint: true,
              errorText: hata),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () {
            if (metin.text.trim().length < 5) {
              yenile(() => hata = 'İşi birkaç kelimeyle anlatın');
              return;
            }
            Navigator.pop(c, metin.text.trim());
          },
          icon: const Icon(Icons.send, size: 18),
          label: const Text('Teklif iste'),
        ),
      ]),
    ),
  );
}

// Üst çubuktaki mesaj düğmesi, okunmamış sohbet sayısını gösterir
class MesajDugmesi extends StatefulWidget {
  const MesajDugmesi({super.key, required this.ben});

  final Kullanici ben;

  @override
  State<MesajDugmesi> createState() => _MesajDugmesiState();
}

class _MesajDugmesiState extends State<MesajDugmesi> {
  late Stream<List<Sohbet>> _sohbetler;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sohbetler = sonDegerli(ServisScope.of(context).sohbetlerim(widget.ben));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Sohbet>>(
        stream: _sohbetler,
        builder: (context, snap) {
          final yeni = (snap.data ?? const <Sohbet>[])
              .where((s) => s.okunmamis(widget.ben.uid))
              .length;
          return IconButton(
            tooltip: yeni == 0 ? 'Mesajlar' : 'Mesajlar, $yeni yeni',
            icon: Badge(
              isLabelVisible: yeni > 0,
              backgroundColor: giderRengi,
              label: Text('$yeni'),
              child: const Icon(Icons.chat_bubble_outline),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      MesajlarEkrani(ben: widget.ben, kaynak: _sohbetler)),
            ),
          );
        },
      );
}

class MesajlarEkrani extends StatelessWidget {
  const MesajlarEkrani({super.key, required this.ben, required this.kaynak});

  final Kullanici ben;
  final Stream<List<Sohbet>> kaynak;

  @override
  Widget build(BuildContext context) {
    final simdi = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Mesajlar')),
      body: StreamBuilder<List<Sohbet>>(
        stream: kaynak,
        builder: (context, snap) {
          if (snap.hasError) {
            return const BosListe(
                Icons.cloud_off, 'Mesajlar şu an yüklenemiyor.');
          }
          final l = snap.data;
          if (l == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (l.isEmpty) {
            return BosListe(
                Icons.chat_bubble_outline,
                ben.rol == Rol.usta
                    ? 'Henüz mesajınız yok.\nBir müşteri ilanından yazabilirsiniz.'
                    : 'Henüz mesajınız yok.\nBir usta ilanından yazabilirsiniz.');
          }
          return ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            children: [
              Kutu(children: [for (final s in l) _satir(context, s, simdi)]),
            ],
          );
        },
      ),
    );
  }

  Widget _satir(BuildContext context, Sohbet s, DateTime simdi) {
    final yeni = s.okunmamis(ben.uid);
    final ad = s.karsiTaraf(ben.uid);
    final zaman = s.sonZaman!;
    final bugun = gunBasi(zaman) == gunBasi(simdi);
    return InkWell(
      onTap: () => sohbetEkraniAc(context, s, ben.uid),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UstaRozeti(ad, boyut: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(ad,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                    ),
                    Text(bugun ? saatYaz(zaman) : yakinGunYaz(zaman, simdi),
                        style: TextStyle(
                            fontSize: 12,
                            color: yeni ? anaRenk : soluk,
                            fontWeight:
                                yeni ? FontWeight.w800 : FontWeight.w600)),
                  ]),
                  const SizedBox(height: 2),
                  Row(children: [
                    Icon(s.tur.ikon, size: 13, color: s.tur.renk),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(s.konu,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              color: soluk,
                              fontWeight: FontWeight.w600)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Row(children: [
                    Expanded(
                      child: Text(
                          '${s.sonGonderen == ben.uid ? 'Siz: ' : ''}${s.sonMesaj}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 13,
                              color: yeni ? murekkep : soluk,
                              fontWeight:
                                  yeni ? FontWeight.w700 : FontWeight.w400)),
                    ),
                    if (yeni)
                      Container(
                        width: 9,
                        height: 9,
                        margin: const EdgeInsets.only(left: 8),
                        decoration: const BoxDecoration(
                            color: anaRenk, shape: BoxShape.circle),
                      ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SohbetEkrani extends StatefulWidget {
  const SohbetEkrani({super.key, required this.sohbet, required this.uid});

  final Sohbet sohbet;
  final String uid;

  @override
  State<SohbetEkrani> createState() => _SohbetEkraniState();
}

class _SohbetEkraniState extends State<SohbetEkrani> {
  final _metin = TextEditingController();
  Stream<List<Mesaj>>? _mesajlar;
  String? _hata;
  bool _gonderiliyor = false;
  int _okunan = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mesajlar == null && _hata == null) _baslat();
  }

  Future<void> _baslat() async {
    final s = ServisScope.of(context);
    try {
      await s.sohbetAc(widget.sohbet);
      if (mounted) setState(() => _mesajlar = s.mesajlar(widget.sohbet.id));
    } catch (e) {
      if (mounted) {
        setState(() => _hata = e is ServisHatasi
            ? e.mesaj
            : 'Sohbet açılamadı. Biraz sonra tekrar deneyin.');
      }
    }
  }

  // Ekranda görülen mesajlar okundu sayılır
  void _okundu(List<Mesaj> l) {
    if (l.isEmpty || l.length == _okunan) return;
    _okunan = l.length;
    if (l.last.gonderen == widget.uid) return;
    final s = ServisScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      s.sohbetOkundu(widget.sohbet, widget.uid).catchError((Object _) {});
    });
  }

  Future<void> _gonder([String? hazir]) async {
    final m = (hazir ?? _metin.text).trim();
    if (m.isEmpty || _gonderiliyor) return;
    setState(() => _gonderiliyor = true);
    final ok = await dene(
        context,
        () =>
            ServisScope.of(context).mesajGonder(widget.sohbet, widget.uid, m));
    if (!mounted) return;
    if (ok) _metin.clear();
    setState(() => _gonderiliyor = false);
  }

  @override
  void dispose() {
    _metin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sohbet;
    final ad = s.karsiTaraf(widget.uid);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          UstaRozeti(ad, boyut: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ad,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                Text(widget.uid == s.musteriId ? 'Usta' : 'Müşteri',
                    style: const TextStyle(
                        fontSize: 12,
                        color: soluk,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ]),
      ),
      body: Column(children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
          decoration: BoxDecoration(
              color: nane, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(s.tur.ikon, size: 18, color: s.tur.renk),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.konu,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
        Expanded(
          child: _hata != null
              ? BosListe(Icons.cloud_off, _hata!)
              : StreamBuilder<List<Mesaj>>(
                  stream: _mesajlar,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const BosListe(
                          Icons.cloud_off, 'Mesajlar şu an yüklenemiyor.');
                    }
                    final l = snap.data;
                    if (l == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    _okundu(l);
                    return l.isEmpty ? _hazirMesajlar() : _liste(l);
                  },
                ),
        ),
        if (_hata == null) _yazmaAlani(),
      ]),
    );
  }

  Widget _hazirMesajlar() {
    final oneriler = widget.uid == widget.sohbet.ustaId
        ? const [
            'Merhaba, bu işi yapabilirim. Ne zaman uygunsunuz?',
            'Merhaba, arızayı biraz daha anlatır mısınız?',
          ]
        : const [
            'Merhaba, bu hafta müsait misiniz?',
            'Merhaba, yaklaşık fiyat söyler misiniz?',
          ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
      children: [
        const Text('İlk mesajı yaz',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        for (final o in oneriler)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: () => _gonder(o),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(o,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13.5)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _liste(List<Mesaj> l) {
    final simdi = DateTime.now();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: l.length,
      itemBuilder: (context, sira) {
        final i = l.length - 1 - sira;
        final m = l[i];
        final yeniGun = i == 0 || gunBasi(l[i - 1].zaman) != gunBasi(m.zaman);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (yeniGun)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(yakinGunYaz(m.zaman, simdi),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12,
                        color: soluk,
                        fontWeight: FontWeight.w700)),
              ),
            m.teklif ? _teklifKarti(m) : _balon(m),
          ],
        );
      },
    );
  }

  Widget _balon(Mesaj m) {
    final benim = m.gonderen == widget.uid;
    const k = Radius.circular(16);
    return Align(
      alignment: benim ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(13, 9, 13, 8),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.76),
        decoration: BoxDecoration(
          color: benim ? anaRenk : Colors.white,
          border: benim ? null : Border.all(color: cizgi),
          borderRadius: BorderRadius.only(
            topLeft: k,
            topRight: k,
            bottomLeft: benim ? k : const Radius.circular(4),
            bottomRight: benim ? const Radius.circular(4) : k,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(m.metin,
                style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: benim ? Colors.white : murekkep)),
            const SizedBox(height: 3),
            Text(saatYaz(m.zaman),
                style: TextStyle(
                    fontSize: 11,
                    color: benim ? const Color(0xFFCDE6E1) : soluk)),
          ],
        ),
      ),
    );
  }

  Widget _teklifKarti(Mesaj m) {
    final benim = m.gonderen == widget.uid;
    final (durum, renk) = switch (m.teklifDurumu) {
      TeklifDurumu.bekliyor => (
          benim ? 'Yanıt bekleniyor' : 'Yanıtını bekliyor',
          const Color(0xFF9A5B00)
        ),
      TeklifDurumu.kabul => ('Kabul edildi', gelirRengi),
      TeklifDurumu.ret => ('Reddedildi', giderRengi),
    };
    final kucuk = const Size(0, 42);
    Future<void> yanitla(bool kabul) => dene(
        context,
        () => ServisScope.of(context)
            .teklifYanitla(widget.sohbet, m, widget.uid, kabul: kabul));
    return Align(
      alignment: benim ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 280,
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: cizgi),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: nane,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(children: [
                const Icon(Icons.sell, size: 16, color: anaRenk),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text('Fiyat teklifi',
                      style: TextStyle(
                          fontSize: 12.5,
                          color: anaRenk,
                          fontWeight: FontWeight.w800)),
                ),
                Text(saatYaz(m.zaman),
                    style: const TextStyle(fontSize: 11, color: soluk)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(paraYaz(m.teklifKurus),
                      style: const TextStyle(
                          fontSize: 24,
                          letterSpacing: -0.6,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(m.metin,
                      style: const TextStyle(fontSize: 13.5, height: 1.4)),
                  const SizedBox(height: 8),
                  Text(durum,
                      style: TextStyle(
                          fontSize: 12.5,
                          color: renk,
                          fontWeight: FontWeight.w800)),
                  if (!benim && m.teklifDurumu == TeklifDurumu.bekliyor) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              minimumSize: kucuk, padding: EdgeInsets.zero),
                          onPressed: () => yanitla(false),
                          child: const Text('Reddet'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: kucuk, padding: EdgeInsets.zero),
                          onPressed: () => yanitla(true),
                          child: const Text('Kabul et'),
                        ),
                      ),
                    ]),
                  ],
                  if (!benim && m.teklifDurumu == TeklifDurumu.kabul) ...[
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: kucuk),
                      onPressed: _randevuAl,
                      icon: const Icon(Icons.event_available, size: 18),
                      label: const Text('Randevu al'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Teklifi kabul eden müşteri aynı usta için gün ve saat seçer
  Future<void> _randevuAl() async {
    final servis = ServisScope.of(context);
    final o = await servis.oturum().firstWhere((o) => o?.profil != null);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => YeniTalepEkrani(
          ben: o!.profil!,
          ilkTur: widget.sohbet.turId,
          tercihUstaId: widget.sohbet.ustaId,
        ),
      ),
    );
  }

  Widget _yazmaAlani() => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: cizgi)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Row(children: [
              if (widget.uid == widget.sohbet.ustaId)
                IconButton(
                  tooltip: 'Teklif ver',
                  color: anaRenk,
                  icon: const Icon(Icons.sell_outlined),
                  onPressed: () => teklifVer(context, widget.sohbet, widget.uid,
                      sohbetiAc: false),
                )
              else
                const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _metin,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: mesajEnUzun,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _gonder(),
                  decoration: const InputDecoration(
                    hintText: 'Mesaj yaz',
                    counterText: '',
                    isDense: true,
                    fillColor: zemin,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                tooltip: 'Gönder',
                onPressed: _gonderiliyor || _mesajlar == null ? null : _gonder,
                icon: const Icon(Icons.send, size: 20),
              ),
            ]),
          ),
        ),
      );
}
