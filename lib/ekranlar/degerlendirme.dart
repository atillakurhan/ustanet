import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../models/yorum.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/tarih.dart';
import 'musteri.dart';
import 'ortak.dart';

String puanYaz(double p) => p.toStringAsFixed(1).replaceAll('.', ',');

// İş bitince müşterinin doldurduğu değerlendirme penceresi
Future<(int, String, List<String>)?> puanSor(BuildContext context, Is is_) {
  var puan = 5;
  final secili = <String>{};
  final yorum = TextEditingController();
  return showModalBottomSheet<(int, String, List<String>)>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (c) => StatefulBuilder(
      builder: (c, yenile) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: UstaRozeti(is_.ustaAdi, boyut: 60)),
              const SizedBox(height: 10),
              Text('${is_.ustaAdi} nasıldı?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800)),
              Text('${is_.tur.ad} · ${tarihYaz(is_.randevu)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: soluk)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i yıldız',
                      onPressed: () => yenile(() => puan = i),
                      icon: Icon(
                          i <= puan
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: yildizRengi,
                          size: 42),
                    ),
                ],
              ),
              Text(puanMetni(puan),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final e in yorumEtiketleri)
                    FilterChip(
                      label: Text(e),
                      selected: secili.contains(e),
                      onSelected: (v) =>
                          yenile(() => v ? secili.add(e) : secili.remove(e)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: yorum,
                minLines: 2,
                maxLines: 5,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                    hintText: 'Yorumunu yaz (isteğe bağlı)', counterText: ''),
              ),
              const SizedBox(height: 8),
              const Text('Yorumun usta profilinde kısa adınla görünür.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: soluk)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(
                    c, (puan, yorum.text.trim(), secili.toList())),
                child: const Text('Değerlendir'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// Ustanın profili: puan dağılımı, uzmanlıklar ve yorumlar.
// Usta kendi profilini açınca (benim) yorumlara yanıt yazabilir.
class UstaDetayEkrani extends StatefulWidget {
  const UstaDetayEkrani(
      {super.key, required this.usta, this.musteri, this.benim = false});

  final Usta usta;

  // Verilirse altta "Randevu al" düğmesi çıkar
  final Kullanici? musteri;
  final bool benim;

  @override
  State<UstaDetayEkrani> createState() => _UstaDetayEkraniState();
}

class _UstaDetayEkraniState extends State<UstaDetayEkrani> {
  late Stream<List<Yorum>> _yorumlar;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _yorumlar = sonDegerli(ServisScope.of(context).yorumlar(widget.usta.uid));
  }

  Future<void> _yanitla(Yorum y) async {
    final k = TextEditingController(text: y.yanit);
    final yanit = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${y.musteriAdi} için yanıt'),
        content: TextField(
          controller: k,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
              hintText: 'Yanıtın herkese görünür', counterText: ''),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(c, k.text),
              child: const Text('Yanıtla')),
        ],
      ),
    );
    if (yanit == null || !mounted) return;
    await dene(context, () => ServisScope.of(context).yorumYanitla(y, yanit));
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.usta;
    final m = widget.musteri;
    return Scaffold(
      appBar: AppBar(title: Text(widget.benim ? 'Değerlendirmelerim' : 'Usta')),
      bottomNavigationBar: m == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => YeniTalepEkrani(
                        ben: m,
                        ilkTur: u.uzmanliklar.firstOrNull,
                        tercihUstaId: u.uid,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.event_available),
                  label: const Text('Randevu al'),
                ),
              ),
            ),
      body: StreamBuilder<List<Yorum>>(
        stream: _yorumlar,
        builder: (context, snap) {
          final l = snap.data ?? const <Yorum>[];
          final yazili = [
            for (final y in l)
              if (y.metin.isNotEmpty || y.etiketler.isNotEmpty) y
          ];
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: Row(children: [
                  UstaRozeti(u.ad, boyut: 60),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.ad,
                            style: const TextStyle(
                                fontSize: 19,
                                letterSpacing: -0.3,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(
                            u.uzmanliklar.map((id) => turBul(id).ad).join(', '),
                            style: const TextStyle(
                                fontSize: 13,
                                color: soluk,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ]),
              ),
              _ozet(u, l),
              if (l.isNotEmpty) _etiketler(l),
              const BolumBasligi('Yorumlar'),
              if (snap.hasError)
                const _BosYazi('Yorumlar şu an yüklenemiyor.')
              else if (yazili.isEmpty)
                const _BosYazi('Henüz yazılı yorum yok.')
              else
                Kutu(children: [for (final y in yazili) _yorum(y)]),
            ],
          );
        },
      ),
    );
  }

  Widget _ozet(Usta u, List<Yorum> l) {
    final ort =
        l.isEmpty ? u.puan : l.fold<int>(0, (t, y) => t + y.puan) / l.length;
    final adet = l.isEmpty ? u.puanSayisi : l.length;
    return Kutu(ic: const EdgeInsets.all(18), children: [
      Row(children: [
        Column(children: [
          Text(adet == 0 ? '–' : puanYaz(ort),
              style: const TextStyle(
                  fontSize: 42,
                  height: 1.1,
                  letterSpacing: -1.5,
                  fontWeight: FontWeight.w800)),
          Yildizlar(ort, boyut: 17),
          const SizedBox(height: 5),
          Text(adet == 0 ? 'Yeni usta' : '$adet değerlendirme',
              style: const TextStyle(
                  fontSize: 12, color: soluk, fontWeight: FontWeight.w600)),
        ]),
        if (l.isNotEmpty) ...[
          const SizedBox(width: 22),
          Expanded(
            child: Column(children: [
              for (var p = 5; p >= 1; p--)
                _cubuk(p, l.where((y) => y.puan == p).length, l.length),
            ]),
          ),
        ],
      ]),
    ]);
  }

  Widget _cubuk(int puan, int adet, int toplam) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          SizedBox(
            width: 12,
            child: Text('$puan',
                style: const TextStyle(
                    fontSize: 12, color: soluk, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: adet / toplam,
                minHeight: 7,
                color: yildizRengi,
                backgroundColor: zemin,
              ),
            ),
          ),
          SizedBox(
            width: 24,
            child: Text('$adet',
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 12, color: soluk)),
          ),
        ]),
      );

  // Müşterilerin en çok seçtiği etiketler
  Widget _etiketler(List<Yorum> l) {
    final sayim = <String, int>{};
    for (final y in l) {
      for (final e in y.etiketler) {
        sayim[e] = (sayim[e] ?? 0) + 1;
      }
    }
    if (sayim.isEmpty) return const SizedBox.shrink();
    final sirali = sayim.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in sirali)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
                color: nane, borderRadius: BorderRadius.circular(10)),
            child: Text('${e.key} · ${e.value}',
                style: const TextStyle(
                    fontSize: 12.5,
                    color: anaRenk,
                    fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }

  Widget _yorum(Yorum y) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text(y.musteriAdi,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              Yildizlar(y.puan.toDouble(), boyut: 15),
            ]),
            const SizedBox(height: 2),
            Text('${y.tur.ad} · ${tarihYaz(y.zaman)}',
                style: const TextStyle(
                    fontSize: 12, color: soluk, fontWeight: FontWeight.w600)),
            if (y.metin.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(y.metin, style: const TextStyle(fontSize: 14, height: 1.45)),
            ],
            if (y.etiketler.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(y.etiketler.join(' · '),
                  style: const TextStyle(
                      fontSize: 12.5,
                      color: anaRenk,
                      fontWeight: FontWeight.w700)),
            ],
            if (y.yanit.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                    color: zemin, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${widget.usta.ad} yanıtladı',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(y.yanit,
                        style: const TextStyle(fontSize: 13, height: 1.4)),
                  ],
                ),
              ),
            if (widget.benim)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                    onPressed: () => _yanitla(y),
                    child: Text(y.yanit.isEmpty ? 'Yanıtla' : 'Yanıtı düzelt')),
              ),
          ],
        ),
      );
}

class _BosYazi extends StatelessWidget {
  const _BosYazi(this.metin);

  final String metin;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Text(metin, style: const TextStyle(color: soluk)),
      );
}
