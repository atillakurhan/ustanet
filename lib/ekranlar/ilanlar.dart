import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../models/sohbet.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/para.dart';
import '../utils/tarih.dart';
import 'mesajlar.dart';
import 'musteri.dart';
import 'ortak.dart';

class IlanKarti extends StatelessWidget {
  const IlanKarti({
    super.key,
    required this.ilan,
    this.telefonGoster = false,
    this.altBilgi,
    this.eylemler = const [],
  });

  final Ilan ilan;

  final bool telefonGoster;

  final Widget? altBilgi;
  final List<Widget> eylemler;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final t = ilan.arizaTuru;
    final fiyatEtiketi =
        ilan.tur == IlanTuru.musteri ? 'Bütçe' : 'Başlangıç fiyatı';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TurIkonu(t),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ilan.baslik,
                          style: tema.titleMedium?.copyWith(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                          '${ilan.sahipAdi} · ${ilan.ilce} · ${tarihYaz(ilan.olusturma)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5,
                              color: soluk,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _durum(),
              ],
            ),
            if (ilan.aciklama.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(ilan.aciklama, maxLines: 4, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, children: [
              _etiket(t.ikon, t.ad, t.renk),
              if (ilan.fiyatKurus > 0)
                _etiket(
                    Icons.payments,
                    '$fiyatEtiketi: ${paraYaz(ilan.fiyatKurus)}',
                    IsDurumu.tamamlandi.renk),
              if (telefonGoster && ilan.telefon.isNotEmpty)
                _etiket(Icons.phone, ilan.telefon, anaRenk),
            ]),
            if (altBilgi != null) ...[const SizedBox(height: 8), altBilgi!],
            if (eylemler.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: eylemler,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _durum() {
    final (metin, renk) = ilan.acik
        ? ('Açık', IsDurumu.tamamlandi.renk)
        : ilan.ustlenildi
            ? ('Üstlenildi', IsDurumu.kabul.renk)
            : ('Kapalı', IsDurumu.iptal.renk);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: renk.withAlpha(30),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(metin,
          style: TextStyle(
              fontSize: 11.5, color: renk, fontWeight: FontWeight.w600)),
    );
  }

  Widget _etiket(IconData ikon, String metin, Color renk) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: renk.withAlpha(22),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ikon, size: 14, color: renk),
          const SizedBox(width: 4),
          Flexible(
            child: Text(metin,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12)),
          ),
        ]),
      );
}

// İlan sahibiyle yazışmayı açar
Widget mesajYazDugmesi(BuildContext context, Ilan ilan, Kullanici ben) =>
    TextButton.icon(
      onPressed: () => sohbetEkraniAc(context, Sohbet.ilan(ilan, ben), ben.uid),
      icon: const Icon(Icons.chat_bubble_outline, size: 18),
      label: const Text('Mesaj yaz'),
    );

// İlandan teklife: usta müşteri ilanına teklif verir, müşteri usta ilanından
// teklif ister. İkisi de sohbeti açar.
Widget teklifDugmesi(BuildContext context, Ilan ilan, Kullanici ben) {
  final sohbet = Sohbet.ilan(ilan, ben);
  final usta = ilan.tur == IlanTuru.musteri;
  return FilledButton.icon(
    style: _kucukDugme,
    onPressed: () => usta
        ? teklifVer(context, sohbet, ben.uid)
        : teklifIste(context, sohbet, ben.uid),
    icon: const Icon(Icons.sell_outlined, size: 17),
    label: Text(usta ? 'Teklif ver' : 'Teklif al'),
  );
}

final ButtonStyle _kucukDugme = FilledButton.styleFrom(
  minimumSize: const Size(0, 42),
  padding: const EdgeInsets.symmetric(horizontal: 14),
  textStyle: const TextStyle(
      fontFamily: 'Jakarta', fontSize: 13.5, fontWeight: FontWeight.w700),
);

Future<bool> onayIste(BuildContext context, String soru, String evet) async {
  final sonuc = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(soru),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Vazgeç')),
        FilledButton(
            onPressed: () => Navigator.pop(c, true), child: Text(evet)),
      ],
    ),
  );
  return sonuc == true;
}

List<Widget> sahipEylemleri(BuildContext context, Ilan ilan) {
  final servis = ServisScope.of(context);
  return [
    if (ilan.acik)
      TextButton.icon(
        onPressed: () async {
          if (await onayIste(context,
              'İlan kapatılsın mı? Artık listede görünmez.', 'Kapat')) {
            if (context.mounted) {
              await dene(context, () => servis.ilanKapat(ilan));
            }
          }
        },
        icon: const Icon(Icons.visibility_off, size: 18),
        label: const Text('Kapat'),
      ),
    TextButton.icon(
      onPressed: () async {
        if (await onayIste(context, 'İlan silinsin mi?', 'Sil')) {
          if (context.mounted) await dene(context, () => servis.ilanSil(ilan));
        }
      },
      icon: const Icon(Icons.delete_outline, size: 18),
      label: const Text('Sil'),
    ),
  ];
}

Widget ustlenenBilgisi(Ilan ilan) => Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: IsDurumu.kabul.renk.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Icon(Icons.engineering, color: IsDurumu.kabul.renk),
        const SizedBox(width: 8),
        Expanded(
          child: Text('${ilan.ustlenenAdi} üstlendi, sizi arayacak.'
              '${ilan.ustlenenTelefon.isEmpty ? '' : ' Telefon: ${ilan.ustlenenTelefon}'}'),
        ),
      ]),
    );

class IlanFormuEkrani extends StatefulWidget {
  const IlanFormuEkrani({
    super.key,
    required this.ben,
    required this.tur,
    this.ilkTur,
    this.ilkAciklama = '',
    this.ilkIlce,
    this.turSecenekleri,
    this.simdi,
  });

  final Kullanici ben;
  final IlanTuru tur;
  final String? ilkTur;
  final String ilkAciklama;
  final String? ilkIlce;

  final List<String>? turSecenekleri;
  final DateTime? simdi;

  @override
  State<IlanFormuEkrani> createState() => _IlanFormuEkraniState();
}

class _IlanFormuEkraniState extends State<IlanFormuEkrani> {
  final _form = GlobalKey<FormState>();
  late final _baslik = TextEditingController();
  late final _aciklama = TextEditingController(text: widget.ilkAciklama);
  late final _fiyat = TextEditingController();
  late final _telefon = TextEditingController(text: widget.ben.telefon);
  late String? _tur = widget.ilkTur;
  late String? _ilce = widget.ilkIlce;
  bool _gonderiliyor = false;

  bool get _musteri => widget.tur == IlanTuru.musteri;

  @override
  void dispose() {
    _baslik.dispose();
    _aciklama.dispose();
    _fiyat.dispose();
    _telefon.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (_tur == null) {
      mesajGoster(context, const ServisHatasi('Bir tür seçin.'));
      return;
    }
    if (!_form.currentState!.validate()) return;
    setState(() => _gonderiliyor = true);
    final servis = ServisScope.of(context);
    final ok = await dene(
      context,
      () => servis.ilanVer(Ilan(
        id: '',
        tur: widget.tur,
        sahipId: widget.ben.uid,
        sahipAdi: widget.ben.ad,
        telefon: _telefon.text.trim(),
        turId: _tur!,
        baslik: _baslik.text.trim(),
        aciklama: _aciklama.text.trim(),
        ilce: _ilce!,
        fiyatKurus: paraOku(_fiyat.text) ?? 0,
        olusturma: widget.simdi ?? DateTime.now(),
      )),
    );
    if (!mounted) return;
    setState(() => _gonderiliyor = false);
    if (ok) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_musteri
            ? 'İlanınız yayında. Bir usta üstlenince burada göreceksiniz.'
            : 'Hizmet ilanınız yayında.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final turler = [
      for (final t in arizaTurleri)
        if (widget.turSecenekleri == null ||
            widget.turSecenekleri!.contains(t.id))
          t,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_musteri ? 'İlan ver' : 'Hizmet ilanı ver')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              _musteri
                  ? 'Ustalarımız ilanınızı görür. Üstlenen usta sizi arar.'
                  : 'Müşteriler ilanınızı görür, arayabilir ya da randevu alabilir.',
              style: const TextStyle(color: soluk),
            ),
            const SizedBox(height: 12),
            Text(_musteri ? 'Ne yaptırmak istiyorsunuz?' : 'Hizmet alanı',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in turler)
                  ChoiceChip(
                    avatar: Icon(t.ikon, size: 18, color: t.renk),
                    label: Text(t.ad),
                    selected: _tur == t.id,
                    onSelected: (_) => setState(() => _tur = t.id),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _baslik,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: 'Başlık',
                hintText: _musteri
                    ? 'Örn. Banyo bataryası değişecek'
                    : 'Örn. Kombi bakımı ve petek temizliği',
              ),
              validator: (v) =>
                  (v ?? '').trim().length < 4 ? 'Kısa bir başlık yazın' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _aciklama,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Açıklama',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v ?? '').trim().length < 5 ? 'Biraz daha anlatın' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _ilce,
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: _musteri ? 'İlçe (İstanbul)' : 'Çalıştığınız ilçe',
                  prefixIcon: const Icon(Icons.location_city)),
              items: [
                for (final i in istanbulIlceleri)
                  DropdownMenuItem(value: i, child: Text(i)),
              ],
              onChanged: (v) => setState(() => _ilce = v),
              validator: (v) => v == null ? 'İlçe seçin' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _fiyat,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _musteri
                    ? 'Bütçe (isteğe bağlı)'
                    : 'Başlangıç fiyatı (isteğe bağlı)',
                prefixIcon: const Icon(Icons.payments),
                suffixText: '₺',
              ),
              validator: (v) =>
                  paraOku(v ?? '') == null ? 'Tutarı rakamla yazın' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefon,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: _musteri
                    ? 'Telefon (sadece üstlenen usta görür)'
                    : 'Müşterilerin arayacağı telefon',
                prefixIcon: const Icon(Icons.phone),
              ),
              validator: (v) =>
                  (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10
                      ? 'Telefon numarası yazın'
                      : null,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _gonderiliyor ? null : _gonder,
              icon: const Icon(Icons.campaign),
              label: const Text('İlanı yayınla'),
            ),
          ],
        ),
      ),
    );
  }
}

class UstaIlanlariEkrani extends StatefulWidget {
  const UstaIlanlariEkrani({super.key, required this.ben});

  final Kullanici ben;

  @override
  State<UstaIlanlariEkrani> createState() => _UstaIlanlariEkraniState();
}

class _UstaIlanlariEkraniState extends State<UstaIlanlariEkrani> {
  late Stream<List<Ilan>> _ilanlar;
  String? _filtre;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ilanlar = sonDegerli(ServisScope.of(context).ilanlar(tur: IlanTuru.usta));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usta ilanları')),
      body: StreamBuilder<List<Ilan>>(
        stream: _ilanlar,
        builder: (context, snap) {
          if (snap.hasError) {
            return BosListe(
                Icons.cloud_off, 'İlanlar yüklenemedi: ${snap.error}');
          }
          final hepsi = snap.data;
          if (hepsi == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final liste = [
            for (final i in hepsi)
              if (i.acik && (_filtre == null || i.turId == _filtre)) i,
          ];
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text('Hepsi'),
                        selected: _filtre == null,
                        onSelected: (_) => setState(() => _filtre = null),
                      ),
                    ),
                    for (final t in arizaTurleri)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          avatar: Icon(t.ikon, size: 16, color: t.renk),
                          label: Text(t.ad),
                          selected: _filtre == t.id,
                          onSelected: (_) => setState(() => _filtre = t.id),
                        ),
                      ),
                  ],
                ),
              ),
              if (liste.isEmpty)
                const BosListe(
                    Icons.campaign, 'Şu an bu alanda usta ilanı yok.')
              else
                for (final i in liste)
                  IlanKarti(
                    ilan: i,
                    telefonGoster: true,
                    eylemler: [
                      teklifDugmesi(context, i, widget.ben),
                      FilledButton.tonalIcon(
                        style: _kucukDugme,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => YeniTalepEkrani(
                              ben: widget.ben,
                              ilkTur: i.turId,
                              tercihUstaId: i.sahipId,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.event_available, size: 18),
                        label: const Text('Randevu al'),
                      ),
                    ],
                  ),
            ],
          );
        },
      ),
    );
  }
}

class UstaIlanSekmesi extends StatefulWidget {
  const UstaIlanSekmesi({super.key, required this.ben, required this.usta});

  final Kullanici ben;
  final Usta usta;

  @override
  State<UstaIlanSekmesi> createState() => _UstaIlanSekmesiState();
}

class _UstaIlanSekmesiState extends State<UstaIlanSekmesi> {
  late Stream<List<Ilan>> _musteriIlanlari;
  late Stream<List<Ilan>> _ustlendiklerim;
  late Stream<List<Ilan>> _benimkiler;
  int _bolum = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = ServisScope.of(context);
    _musteriIlanlari = sonDegerli(s.ilanlar(tur: IlanTuru.musteri));
    _ustlendiklerim = sonDegerli(s.ustlendigimIlanlar(widget.ben.uid));
    _benimkiler = sonDegerli(s.benimIlanlarim(widget.ben.uid));
  }

  Future<void> _ustlen(Ilan ilan) async {
    final evet = await onayIste(
        context,
        '"${ilan.baslik}" ilanını üstlenmek istiyor musunuz? '
            'Müşterinin telefonu size açılır, sizin adınız ve telefonunuz müşteriye görünür.',
        'Üstlen');
    if (!evet || !mounted) return;
    final ok = await dene(
        context, () => ServisScope.of(context).ilanUstlen(ilan, widget.usta));
    if (ok && mounted) {
      setState(() => _bolum = 1);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'İlanı üstlendiniz. Müşteriyi arayıp randevuyu ayarlayın.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Müşteri')),
              ButtonSegment(value: 1, label: Text('Üstlendiğim')),
              ButtonSegment(value: 2, label: Text('İlanlarım')),
            ],
            selected: {_bolum},
            onSelectionChanged: (s) => setState(() => _bolum = s.first),
          ),
        ),
        Expanded(
          child: switch (_bolum) {
            0 => _liste(_musteriIlanlari, (l) {
                final acik = [
                  for (final i in l)
                    if (i.acik) i
                ];
                acik.sort((a, b) {
                  final ab = widget.usta.bakar(a.turId) ? 0 : 1;
                  final bb = widget.usta.bakar(b.turId) ? 0 : 1;
                  return ab != bb
                      ? ab - bb
                      : b.olusturma.compareTo(a.olusturma);
                });
                return acik;
              },
                  'Şu an açık müşteri ilanı yok.',
                  (i) => IlanKarti(
                        ilan: i,
                        eylemler: [
                          teklifDugmesi(context, i, widget.ben),
                          FilledButton.tonalIcon(
                            style: _kucukDugme,
                            onPressed: () => _ustlen(i),
                            icon: const Icon(Icons.handshake, size: 18),
                            label: const Text('Üstlen'),
                          ),
                        ],
                      )),
            1 => _liste(
                _ustlendiklerim,
                (l) => l,
                'Henüz üstlendiğiniz ilan yok.',
                (i) => IlanKarti(
                      ilan: i,
                      telefonGoster: true,
                      altBilgi: const Text(
                          'Müşteriyle randevu gününü ve ücreti konuşun.',
                          style: TextStyle(fontSize: 13, color: soluk)),
                      eylemler: [mesajYazDugmesi(context, i, widget.ben)],
                    )),
            _ => Stack(children: [
                _liste(
                    _benimkiler,
                    (l) => l,
                    'Henüz hizmet ilanınız yok.\nMüşterilerin sizi bulması için bir ilan verin.',
                    (i) => IlanKarti(
                        ilan: i, eylemler: sahipEylemleri(context, i))),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton.extended(
                    heroTag: 'ustaIlanVer',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => IlanFormuEkrani(
                          ben: widget.ben,
                          tur: IlanTuru.usta,
                          turSecenekleri: widget.usta.uzmanliklar.isEmpty
                              ? null
                              : widget.usta.uzmanliklar,
                          ilkTur: widget.usta.uzmanliklar.firstOrNull,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.campaign),
                    label: const Text('İlan ver'),
                  ),
                ),
              ]),
          },
        ),
      ],
    );
  }

  Widget _liste(Stream<List<Ilan>> akis, List<Ilan> Function(List<Ilan>) secim,
      String bos, Widget Function(Ilan) kart) {
    return StreamBuilder<List<Ilan>>(
      stream: akis,
      builder: (context, snap) {
        if (snap.hasError) {
          return BosListe(
              Icons.cloud_off, 'İlanlar yüklenemedi: ${snap.error}');
        }
        final l = snap.data;
        if (l == null) return const Center(child: CircularProgressIndicator());
        final liste = secim(l);
        if (liste.isEmpty) {
          return ListView(children: [
            KarsilamaKarti(baslik: 'İlan yok', alt: bos, gorsel: 'ilan'),
          ]);
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [for (final i in liste) kart(i)],
        );
      },
    );
  }
}
