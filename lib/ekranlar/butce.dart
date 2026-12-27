import 'package:flutter/material.dart';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/para.dart';
import '../utils/tarih.dart';
import 'ilanlar.dart' show onayIste;
import 'is_detay.dart';
import 'ortak.dart';

// Koyu yeşil özet kartı: ayın kalanı, gelir, gider ve hedef
class ButceKarti extends StatelessWidget {
  const ButceKarti({
    super.key,
    required this.ozet,
    required this.hedefKurus,
    this.onTap,
    this.hedefDegistir,
  });

  final AyOzeti ozet;
  final int hedefKurus;
  final VoidCallback? onTap;
  final VoidCallback? hedefDegistir;

  @override
  Widget build(BuildContext context) {
    const acik = Color(0xFFCDE6E1);
    final oran =
        hedefKurus <= 0 ? 0.0 : (ozet.gelir / hedefKurus).clamp(0.0, 1.0);

    Widget taraf(IconData ikon, String ad, int tutar) => Expanded(
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(ikon, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ad,
                      style: const TextStyle(
                          color: acik,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(paraYaz(tutar),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ]),
        );

    return Card(
      color: anaRenk,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text('${ayYaz(ozet.ay)} kalan',
                      style: const TextStyle(
                          color: acik,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
                if (onTap != null)
                  const Icon(Icons.chevron_right, color: acik, size: 20),
              ]),
              const SizedBox(height: 2),
              Text(paraYaz(ozet.kalan),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      height: 1.2,
                      letterSpacing: -1,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Row(children: [
                taraf(Icons.south_west, 'Gelir', ozet.gelir),
                const SizedBox(width: 12),
                taraf(Icons.north_east, 'Gider', ozet.gider),
              ]),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: oran,
                  minHeight: 7,
                  color: ikinciRenk,
                  backgroundColor: Colors.white.withAlpha(36),
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Text(
                    hedefKurus <= 0
                        ? 'Aylık hedef belirlenmedi'
                        : 'Hedef ${paraYaz(hedefKurus)} · %${(oran * 100).round()}',
                    style: const TextStyle(
                        color: acik,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                if (hedefDegistir != null)
                  InkWell(
                    onTap: hedefDegistir,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(hedefKurus <= 0 ? 'Hedef koy' : 'Değiştir',
                          style: const TextStyle(
                              color: ikinciRenk,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class ButceSekmesi extends StatefulWidget {
  const ButceSekmesi({
    super.key,
    required this.uid,
    required this.isler,
    required this.defter,
    required this.isAkisi,
    required this.simdi,
  });

  final String uid;
  final List<Is> isler;
  final UstaDefteri defter;
  final Stream<List<Is>> isAkisi;
  final DateTime simdi;

  @override
  State<ButceSekmesi> createState() => _ButceSekmesiState();
}

class _ButceSekmesiState extends State<ButceSekmesi> {
  late DateTime _ay = DateTime(widget.simdi.year, widget.simdi.month);
  HareketTuru? _filtre;

  void _ayDegis(int n) =>
      setState(() => _ay = DateTime(_ay.year, _ay.month + n));

  Future<void> _hedefSor() async {
    final kontrol =
        TextEditingController(text: paraGirdiMetni(widget.defter.hedefKurus));
    final k = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Aylık gelir hedefi'),
        content: TextField(
          controller: kontrol,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
              labelText: 'Hedef (₺)', prefixIcon: Icon(Icons.flag)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () => Navigator.pop(c, paraOku(kontrol.text)),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (k == null || !mounted) return;
    await dene(
        context, () => ServisScope.of(context).hedefKaydet(widget.uid, k));
  }

  @override
  Widget build(BuildContext context) {
    final ozet = ayOzeti(_ay, widget.defter, widget.isler);
    final buAy = DateTime(widget.simdi.year, widget.simdi.month);
    final sonAylar = [
      for (var i = 5; i >= 0; i--)
        ayOzeti(
            DateTime(buAy.year, buAy.month - i), widget.defter, widget.isler),
    ];
    final satirlar = [
      for (final s in ozet.satirlar)
        if (_filtre == null || s.gelir == (_filtre == HareketTuru.gelir)) s,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            IconButton(
                tooltip: 'Önceki ay',
                onPressed: () => _ayDegis(-1),
                icon: const Icon(Icons.chevron_left)),
            Expanded(
              child: Text(ayYaz(_ay),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            IconButton(
                tooltip: 'Sonraki ay',
                onPressed: _ay.isBefore(buAy) ? () => _ayDegis(1) : null,
                icon: const Icon(Icons.chevron_right)),
          ]),
        ),
        ButceKarti(
          ozet: ozet,
          hedefKurus: widget.defter.hedefKurus,
          hedefDegistir: _hedefSor,
        ),
        if (_ay == buAy) _hedefKarti(ozet),
        const BolumBasligi('Son 6 ay'),
        Kutu(ic: const EdgeInsets.fromLTRB(14, 14, 14, 10), children: [
          _Grafik(
            aylar: sonAylar,
            secili: _ay,
            sec: (a) => setState(() => _ay = a),
          ),
        ]),
        if (ozet.bekleyen.isNotEmpty) ...[
          const BolumBasligi('Bekleyen ödemeler'),
          Kutu(children: [for (final i in ozet.bekleyen) _bekleyen(i)]),
        ],
        if (ozet.gider > 0) ...[
          const BolumBasligi('Para nereye gitti?'),
          Kutu(
            cizgili: false,
            ic: const EdgeInsets.symmetric(vertical: 6),
            children: [
              for (final e in ozet.giderDagilimi.entries)
                _dagilim(e.key, e.value, ozet.gider),
            ],
          ),
        ],
        const BolumBasligi('Hareketler'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Wrap(spacing: 8, children: [
            for (final (ad, tur) in [
              ('Tümü', null),
              ('Gelir', HareketTuru.gelir),
              ('Gider', HareketTuru.gider),
            ])
              ChoiceChip(
                label: Text(ad),
                selected: _filtre == tur,
                onSelected: (_) => setState(() => _filtre = tur),
              ),
          ]),
        ),
        if (satirlar.isEmpty)
          const KarsilamaKarti(
            baslik: 'Kayıt yok',
            alt: 'Malzeme, yakıt gibi giderlerini ekle, ne kaldığını gör.',
            gorsel: 'butce',
          )
        else
          Kutu(children: [for (final s in satirlar) _satir(s)]),
      ],
    );
  }

  Widget _hedefKarti(AyOzeti o) {
    final hedef = widget.defter.hedefKurus;
    final kalan = hedef - o.gelir;
    final alinacak = o.bekleyen.fold<int>(0, (t, i) => t + i.ucretKurus);
    final (baslik, alt) = hedef <= 0
        ? ('Bu ay ne kadar kazanmak istiyorsun?', 'Bir hedef koy, takip et.')
        : kalan <= 0
            ? ('Hedefi tutturdun!', 'Bu ay ${paraYaz(o.gelir)} kazandın.')
            : (
                'Hedefe ${paraYaz(kalan)} kaldı',
                alinacak > 0
                    ? '${paraYaz(alinacak)} bekleyen ödemen var.'
                    : 'Böyle devam.'
              );
    return KarsilamaKarti(baslik: baslik, alt: alt, gorsel: 'butce');
  }

  Widget _bekleyen(Is i) => ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 2, 10, 2),
        leading: TurIkonu(i.tur, boyut: 40),
        title: Text(i.musteriAdi, style: _kalin),
        subtitle: Text('${paraYaz(i.ucretKurus)} · ${gunYaz(i.randevu)}',
            style: _altYazi),
        trailing: FilledButton.tonal(
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
          onPressed: () =>
              dene(context, () => ServisScope.of(context).odemeAlindi(i, true)),
          child: const Text('Aldım'),
        ),
        onTap: () => _isAc(i),
      );

  void _isAc(Is i) => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => IsDetayEkrani(
                isId: i.id, kaynak: widget.isAkisi, rol: Rol.usta)),
      );

  Widget _dagilim(Kategori k, int tutar, int toplam) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(children: [
          IkonKutusu(k.ikon, renk: k.renk, boyut: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(children: [
              Row(children: [
                Expanded(child: Text(k.ad, style: _kalin)),
                Text(paraYaz(tutar), style: _kalin),
                SizedBox(
                  width: 44,
                  child: Text('%${(tutar * 100 / toplam).round()}',
                      textAlign: TextAlign.right, style: _altYazi),
                ),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: tutar / toplam,
                  minHeight: 5,
                  color: k.renk,
                  backgroundColor: zemin,
                ),
              ),
            ]),
          ),
        ]),
      );

  Widget _satir(ButceSatiri s) {
    final i = s.is_;
    final h = s.hareket;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      leading: i != null
          ? TurIkonu(i.tur, boyut: 40)
          : IkonKutusu(h!.kategori.ikon, renk: h.kategori.renk),
      title: Text(
          i != null
              ? i.musteriAdi
              : (h!.aciklama.isEmpty ? h.kategori.ad : h.aciklama),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _kalin),
      subtitle: Text(
          '${i != null ? '${i.tur.ad} işi' : h!.kategori.ad} · ${gunYaz(s.tarih)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _altYazi),
      trailing: Text('${s.gelir ? '+' : '−'}${paraYaz(s.tutar)}',
          style: TextStyle(
              fontSize: 14,
              color: s.gelir ? gelirRengi : giderRengi,
              fontWeight: FontWeight.w800)),
      onTap: () => i != null
          ? _isAc(i)
          : hareketFormu(context, widget.uid, widget.simdi, eski: h),
    );
  }
}

const _kalin = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
const _altYazi =
    TextStyle(fontSize: 12.5, color: soluk, fontWeight: FontWeight.w600);

// Aylık gelir ve gider çubukları. Bir aya dokununca o ay açılır.
class _Grafik extends StatelessWidget {
  const _Grafik({required this.aylar, required this.secili, required this.sec});

  final List<AyOzeti> aylar;
  final DateTime secili;
  final void Function(DateTime) sec;

  @override
  Widget build(BuildContext context) {
    var enCok = 1;
    for (final a in aylar) {
      if (a.gelir > enCok) enCok = a.gelir;
      if (a.gider > enCok) enCok = a.gider;
    }
    Widget cubuk(int tutar, Color renk) => Container(
          width: 13,
          height: tutar == 0 ? 2 : 6 + 104 * tutar / enCok,
          decoration: BoxDecoration(
            color: renk,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );
    Widget aciklama(Color renk, String ad) => Row(children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                  color: renk, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(ad, style: _altYazi),
        ]);

    return Column(children: [
      Row(children: [
        aciklama(anaRenk, 'Gelir'),
        const SizedBox(width: 16),
        aciklama(ikinciRenk, 'Gider'),
      ]),
      const SizedBox(height: 10),
      SizedBox(
        height: 146,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final a in aylar)
              Expanded(
                child: Semantics(
                  label:
                      '${ayYaz(a.ay)}: gelir ${paraYaz(a.gelir)}, gider ${paraYaz(a.gider)}',
                  button: true,
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => sec(a.ay),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            cubuk(a.gelir, anaRenk),
                            const SizedBox(width: 3),
                            cubuk(a.gider, ikinciRenk),
                          ],
                        ),
                        const Divider(),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: a.ay == secili ? nane : null,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(kisaAyYaz(a.ay),
                              style: TextStyle(
                                  fontSize: 12,
                                  color: a.ay == secili ? anaRenk : soluk,
                                  fontWeight: a.ay == secili
                                      ? FontWeight.w800
                                      : FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}

// Gelir / gider ekleme ve düzeltme penceresi
Future<void> hareketFormu(BuildContext context, String uid, DateTime simdi,
        {Hareket? eski}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _HareketFormu(
          uid: uid, simdi: simdi, eski: eski, servis: ServisScope.of(context)),
    );

class _HareketFormu extends StatefulWidget {
  const _HareketFormu({
    required this.uid,
    required this.simdi,
    required this.eski,
    required this.servis,
  });

  final String uid;
  final DateTime simdi;
  final Hareket? eski;
  final Servis servis;

  @override
  State<_HareketFormu> createState() => _HareketFormuState();
}

class _HareketFormuState extends State<_HareketFormu> {
  late HareketTuru _tur = widget.eski?.tur ?? HareketTuru.gider;
  late String _kategori = widget.eski?.kategoriId ?? 'malzeme';
  late DateTime _tarih = widget.eski?.tarih ?? widget.simdi;
  late final _tutar =
      TextEditingController(text: paraGirdiMetni(widget.eski?.tutarKurus ?? 0));
  late final _aciklama =
      TextEditingController(text: widget.eski?.aciklama ?? '');
  String? _hata;

  @override
  void dispose() {
    _tutar.dispose();
    _aciklama.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    final k = paraOku(_tutar.text);
    if (k == null || k <= 0) {
      setState(() => _hata = 'Geçerli bir tutar yazın');
      return;
    }
    final ok = await dene(
      context,
      () => widget.servis.hareketKaydet(
        widget.uid,
        Hareket(
          id: widget.eski?.id ?? '',
          tur: _tur,
          kategoriId: _kategori,
          tutarKurus: k,
          tarih: _tarih,
          aciklama: _aciklama.text.trim(),
        ),
      ),
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text(
                    widget.eski == null ? 'Hareket ekle' : 'Hareketi düzelt',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              if (widget.eski != null)
                IconButton(
                  tooltip: 'Sil',
                  icon: const Icon(Icons.delete_outline, color: giderRengi),
                  onPressed: () async {
                    if (!await onayIste(
                        context, 'Bu kayıt silinsin mi?', 'Sil')) {
                      return;
                    }
                    if (!context.mounted) return;
                    final ok = await dene(
                        context,
                        () => widget.servis
                            .hareketSil(widget.uid, widget.eski!.id));
                    if (ok && context.mounted) Navigator.pop(context);
                  },
                ),
            ]),
            const SizedBox(height: 10),
            SegmentedButton<HareketTuru>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: HareketTuru.gider, label: Text('Gider')),
                ButtonSegment(value: HareketTuru.gelir, label: Text('Gelir')),
              ],
              selected: {_tur},
              onSelectionChanged: (s) => setState(() {
                _tur = s.first;
                _kategori = kategoriler.firstWhere((k) => k.tur == _tur).id;
              }),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _tutar,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                  labelText: 'Tutar (₺)',
                  prefixIcon: const Icon(Icons.payments),
                  errorText: _hata),
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in kategoriler)
                if (k.tur == _tur)
                  ChoiceChip(
                    avatar: Icon(k.ikon, size: 17, color: k.renk),
                    label: Text(k.ad),
                    selected: _kategori == k.id,
                    onSelected: (_) => setState(() => _kategori = k.id),
                  ),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: _aciklama,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Açıklama (isteğe bağlı)',
                  prefixIcon: Icon(Icons.notes)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final t = await showDatePicker(
                  context: context,
                  initialDate: _tarih,
                  firstDate: DateTime(widget.simdi.year - 3),
                  lastDate: widget.simdi,
                );
                if (t != null) setState(() => _tarih = t);
              },
              icon: const Icon(Icons.event),
              label: Text(yakinGunYaz(_tarih, widget.simdi)),
            ),
            const SizedBox(height: 14),
            FilledButton(onPressed: _kaydet, child: const Text('Kaydet')),
          ],
        ),
      ),
    );
  }
}
