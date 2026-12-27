import 'package:flutter/material.dart';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/tarih.dart';
import 'ilanlar.dart' show onayIste;
import 'ortak.dart';

enum _Suzgec { hepsi, yapilacak, hatirlatma, is_ }

class NotlarSekmesi extends StatefulWidget {
  const NotlarSekmesi({
    super.key,
    required this.uid,
    required this.defter,
    required this.isler,
    required this.simdi,
  });

  final String uid;
  final UstaDefteri defter;
  final List<Is> isler;
  final DateTime simdi;

  @override
  State<NotlarSekmesi> createState() => _NotlarSekmesiState();
}

class _NotlarSekmesiState extends State<NotlarSekmesi> {
  _Suzgec _suzgec = _Suzgec.hepsi;
  String _ara = '';

  bool _uyar(UstaNotu n) {
    final uygun = switch (_suzgec) {
      _Suzgec.hepsi => true,
      _Suzgec.yapilacak => n.tamamlanan < n.maddeler.length,
      _Suzgec.hatirlatma => n.hatirlat != null,
      _Suzgec.is_ => n.isId.isNotEmpty,
    };
    if (!uygun || _ara.isEmpty) return uygun;
    final metin = [n.baslik, n.metin, for (final m in n.maddeler) m.metin]
        .join(' ')
        .toLowerCase();
    return metin.contains(_ara.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final notlar = widget.defter.notlar.where(_uyar).toList();
    // İki sütun: sıradaki not kısa kalan sütuna gider
    final sutunlar = [<UstaNotu>[], <UstaNotu>[]];
    final boylar = [0, 0];
    for (final n in notlar) {
      final s = boylar[0] <= boylar[1] ? 0 : 1;
      sutunlar[s].add(n);
      boylar[s] += 4 +
          (n.metin.length ~/ 18) +
          n.maddeler.length.clamp(0, 5) * 2 +
          (n.hatirlat == null ? 0 : 2) +
          (n.isId.isEmpty ? 0 : 2);
    }
    final tum = widget.defter.notlar;
    final acik =
        tum.fold<int>(0, (t, n) => t + n.maddeler.length - n.tamamlanan);
    final yaklasan = tum
        .where((n) => n.hatirlat != null && n.hatirlat!.isAfter(widget.simdi))
        .length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (tum.isNotEmpty)
          KarsilamaKarti(
            baslik: acik == 0 ? 'Hepsi tamam' : '$acik madde yapılacak',
            alt: yaklasan == 0
                ? '${tum.length} notun var.'
                : '${tum.length} not, $yaklasan hatırlatma.',
            gorsel: 'notlar',
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _ara = v.trim()),
            decoration: const InputDecoration(
              hintText: 'Notlarda ara',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final (ad, s) in [
                ('Tümü', _Suzgec.hepsi),
                ('Yapılacak', _Suzgec.yapilacak),
                ('Hatırlatma', _Suzgec.hatirlatma),
                ('İş notu', _Suzgec.is_),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(ad),
                    selected: _suzgec == s,
                    onSelected: (_) => setState(() => _suzgec = s),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (tum.isNotEmpty && notlar.isEmpty)
          const BosListe(Icons.search_off, 'Buna uyan not yok.')
        else if (notlar.isEmpty)
          const KarsilamaKarti(
            baslik: 'Not yok',
            alt:
                'Malzeme listesi, müşteri bilgisi, aklında kalsın istediğin her şey.',
            gorsel: 'notlar',
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, s) in sutunlar.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Column(children: [
                      for (final n in s)
                        NotKarti(
                          not: n,
                          uid: widget.uid,
                          simdi: widget.simdi,
                          is_: widget.isler
                              .where((x) => x.id == n.isId)
                              .firstOrNull,
                        ),
                    ]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class NotKarti extends StatelessWidget {
  const NotKarti({
    super.key,
    required this.not,
    required this.uid,
    required this.simdi,
    this.is_,
  });

  final UstaNotu not;
  final String uid;
  final DateTime simdi;
  final Is? is_;

  @override
  Widget build(BuildContext context) {
    final gecikti = not.hatirlat != null && not.hatirlat!.isBefore(simdi);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: notRenkleri[not.renk],
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: not.renk == 0 ? cizgi : Colors.transparent),
      ),
      child: InkWell(
        onTap: () => notAc(context, uid, simdi, eski: not),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Text(not.baslik.isEmpty ? 'Not' : not.baslik,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.25,
                          fontWeight: FontWeight.w800)),
                ),
                if (not.sabit)
                  const Icon(Icons.push_pin, size: 15, color: anaRenk),
              ]),
              if (not.metin.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(not.metin,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.4)),
              ],
              if (not.maddeler.isNotEmpty) ...[
                const SizedBox(height: 6),
                for (final (i, m) in not.maddeler.indexed.take(5))
                  InkWell(
                    onTap: () => dene(
                        context,
                        () => ServisScope.of(context)
                            .notKaydet(uid, not.maddeCevir(i))),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                                m.tamam
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank,
                                size: 18,
                                color: m.tamam ? anaRenk : soluk),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(m.metin,
                                  style: TextStyle(
                                      fontSize: 13,
                                      height: 1.35,
                                      color: m.tamam ? soluk : murekkep,
                                      decoration: m.tamam
                                          ? TextDecoration.lineThrough
                                          : null)),
                            ),
                          ]),
                    ),
                  ),
                const SizedBox(height: 4),
                Text('${not.tamamlanan} / ${not.maddeler.length} tamam',
                    style: _kucuk),
              ],
              if (not.hatirlat != null) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.alarm,
                      size: 14, color: gecikti ? giderRengi : anaRenk),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                        '${yakinGunYaz(not.hatirlat!, simdi)} ${saatYaz(not.hatirlat!)}',
                        style: _kucuk.copyWith(
                            color: gecikti ? giderRengi : anaRenk,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
              ],
              if (is_ != null) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Icon(is_!.tur.ikon, size: 14, color: is_!.tur.renk),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                        '${is_!.tur.ad} · ${yakinGunYaz(is_!.randevu, simdi)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _kucuk),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _kucuk =
    TextStyle(fontSize: 12, color: soluk, fontWeight: FontWeight.w600);

Future<void> notAc(BuildContext context, String uid, DateTime simdi,
        {UstaNotu? eski, String isId = '', String baslik = ''}) =>
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotDuzenleEkrani(
            uid: uid, simdi: simdi, eski: eski, isId: isId, baslik: baslik),
      ),
    );

class NotDuzenleEkrani extends StatefulWidget {
  const NotDuzenleEkrani({
    super.key,
    required this.uid,
    required this.simdi,
    this.eski,
    this.isId = '',
    this.baslik = '',
  });

  final String uid;
  final DateTime simdi;
  final UstaNotu? eski;
  final String isId;
  final String baslik;

  @override
  State<NotDuzenleEkrani> createState() => _NotDuzenleEkraniState();
}

class _NotDuzenleEkraniState extends State<NotDuzenleEkrani> {
  late final _baslik =
      TextEditingController(text: widget.eski?.baslik ?? widget.baslik);
  late final _metin = TextEditingController(text: widget.eski?.metin ?? '');
  final _yeniMadde = TextEditingController();
  final _maddeOdak = FocusNode();
  late final List<NotMaddesi> _maddeler = [...?widget.eski?.maddeler];
  late int _renk = widget.eski?.renk ?? 0;
  late bool _sabit = widget.eski?.sabit ?? false;
  late DateTime? _hatirlat = widget.eski?.hatirlat;

  @override
  void dispose() {
    _baslik.dispose();
    _metin.dispose();
    _yeniMadde.dispose();
    _maddeOdak.dispose();
    super.dispose();
  }

  void _maddeEkle() {
    final m = _yeniMadde.text.trim();
    if (m.isEmpty) return;
    setState(() => _maddeler.add(NotMaddesi(m)));
    _yeniMadde.clear();
    _maddeOdak.requestFocus();
  }

  Future<void> _kaydet() async {
    _maddeEkle();
    if (_baslik.text.trim().isEmpty &&
        _metin.text.trim().isEmpty &&
        _maddeler.isEmpty) {
      mesajGoster(context, const ServisHatasi('Boş not kaydedilmez.'));
      return;
    }
    final ok = await dene(
      context,
      () => ServisScope.of(context).notKaydet(
        widget.uid,
        UstaNotu(
          id: widget.eski?.id ?? '',
          baslik: _baslik.text.trim(),
          metin: _metin.text.trim(),
          maddeler: _maddeler,
          renk: _renk,
          sabit: _sabit,
          hatirlat: _hatirlat,
          isId: widget.eski?.isId ?? widget.isId,
          guncelleme: widget.simdi,
        ),
      ),
    );
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _hatirlatSec() async {
    final ilk = _hatirlat ?? widget.simdi.add(const Duration(days: 1));
    final gun = await showDatePicker(
      context: context,
      initialDate: ilk,
      firstDate: ilk.isBefore(widget.simdi) ? ilk : widget.simdi,
      lastDate: DateTime(widget.simdi.year + 2),
    );
    if (gun == null || !mounted) return;
    final saat = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: _hatirlat?.hour ?? 9, minute: 0));
    if (saat == null) return;
    setState(() => _hatirlat =
        DateTime(gun.year, gun.month, gun.day, saat.hour, saat.minute));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.eski == null ? 'Yeni not' : 'Not'),
        actions: [
          IconButton(
            tooltip: _sabit ? 'Sabitlemeyi kaldır' : 'Başa sabitle',
            icon: Icon(_sabit ? Icons.push_pin : Icons.push_pin_outlined,
                color: _sabit ? anaRenk : null),
            onPressed: () => setState(() => _sabit = !_sabit),
          ),
          if (widget.eski != null)
            IconButton(
              tooltip: 'Sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (!await onayIste(context, 'Bu not silinsin mi?', 'Sil')) {
                  return;
                }
                if (!context.mounted) return;
                final ok = await dene(
                    context,
                    () => ServisScope.of(context)
                        .notSil(widget.uid, widget.eski!.id));
                if (ok && context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: _kaydet, child: const Text('Kaydet')),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          TextField(
            controller: _baslik,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(hintText: 'Başlık'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _metin,
            minLines: 4,
            maxLines: 10,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Notunuzu yazın'),
          ),
          const _KucukBaslik('Yapılacaklar'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(children: [
              for (final (i, m) in _maddeler.indexed)
                CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.only(left: 6, right: 4),
                  dense: true,
                  value: m.tamam,
                  onChanged: (v) => setState(
                      () => _maddeler[i] = NotMaddesi(m.metin, v ?? false)),
                  title: Text(m.metin,
                      style: TextStyle(
                          fontSize: 14,
                          color: m.tamam ? soluk : murekkep,
                          decoration:
                              m.tamam ? TextDecoration.lineThrough : null)),
                  secondary: IconButton(
                    tooltip: 'Maddeyi sil',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _maddeler.removeAt(i)),
                  ),
                ),
              TextField(
                controller: _yeniMadde,
                focusNode: _maddeOdak,
                onSubmitted: (_) => _maddeEkle(),
                decoration: InputDecoration(
                  hintText: 'Madde ekle',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  prefixIcon: const Icon(Icons.add),
                  suffixIcon: IconButton(
                      tooltip: 'Ekle',
                      onPressed: _maddeEkle,
                      icon: const Icon(Icons.check)),
                ),
              ),
            ]),
          ),
          const _KucukBaslik('Hatırlatma'),
          OutlinedButton.icon(
            onPressed: _hatirlatSec,
            icon: const Icon(Icons.alarm),
            label: Text(_hatirlat == null
                ? 'Gün ve saat seç'
                : '${yakinGunYaz(_hatirlat!, widget.simdi)}, ${saatYaz(_hatirlat!)}'),
          ),
          if (_hatirlat != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                  onPressed: () => setState(() => _hatirlat = null),
                  child: const Text('Hatırlatmayı kaldır')),
            ),
          const _KucukBaslik('Renk'),
          Wrap(spacing: 12, children: [
            for (final (i, r) in notRenkleri.indexed)
              Semantics(
                button: true,
                selected: _renk == i,
                label: 'Renk ${i + 1}',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _renk = i),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: r,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _renk == i ? anaRenk : cizgi,
                          width: _renk == i ? 2.5 : 1),
                    ),
                    child: _renk == i
                        ? const Icon(Icons.check, size: 18, color: anaRenk)
                        : null,
                  ),
                ),
              ),
          ]),
        ],
      ),
    );
  }
}

class _KucukBaslik extends StatelessWidget {
  const _KucukBaslik(this.metin);

  final String metin;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 0, 8),
        child: Text(metin,
            style: const TextStyle(
                fontSize: 13, color: soluk, fontWeight: FontWeight.w700)),
      );
}
