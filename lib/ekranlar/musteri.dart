import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/para.dart';
import '../utils/tarih.dart';
import 'degerlendirme.dart';
import 'ilanlar.dart';
import 'is_detay.dart';
import 'mesajlar.dart';
import 'ortak.dart';

class MusteriAnaEkrani extends StatefulWidget {
  const MusteriAnaEkrani({super.key, required this.ben});

  final Kullanici ben;

  @override
  State<MusteriAnaEkrani> createState() => _MusteriAnaEkraniState();
}

class _MusteriAnaEkraniState extends State<MusteriAnaEkrani> {
  late Stream<List<Is>> _isler;
  late Stream<List<Ilan>> _ilanlarim;
  late Stream<List<Usta>> _ustalar;
  int _sekme = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = ServisScope.of(context);
    _isler = sonDegerli(s.musteriIsleri(widget.ben.uid));
    _ilanlarim = sonDegerli(s.benimIlanlarim(widget.ben.uid));
    _ustalar = sonDegerli(s.ustalar());
  }

  void _ac(Widget ekran) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ekran));

  void _isAc(Is i) =>
      _ac(IsDetayEkrani(isId: i.id, kaynak: _isler, rol: Rol.musteri));

  @override
  Widget build(BuildContext context) {
    final servis = ServisScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
            const ['UstaNet', 'Randevularım', 'İlanlar', 'Hesabım'][_sekme]),
        actions: [
          MesajDugmesi(ben: widget.ben),
          IconButton(
            tooltip: 'Çıkış',
            icon: const Icon(Icons.logout),
            onPressed: servis.cikisYap,
          ),
        ],
      ),
      floatingActionButton: switch (_sekme) {
        0 || 1 => FloatingActionButton.extended(
            onPressed: () => _ac(YeniTalepEkrani(ben: widget.ben)),
            icon: const Icon(Icons.add),
            label: const Text('Usta çağır'),
          ),
        2 => FloatingActionButton.extended(
            onPressed: () =>
                _ac(IlanFormuEkrani(ben: widget.ben, tur: IlanTuru.musteri)),
            icon: const Icon(Icons.campaign),
            label: const Text('İlan ver'),
          ),
        _ => null,
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _sekme,
        onDestinationSelected: (i) => setState(() => _sekme = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Ana sayfa'),
          NavigationDestination(
              icon: Icon(Icons.event_outlined),
              selectedIcon: Icon(Icons.event),
              label: 'Randevular'),
          NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'İlanlar'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Hesabım'),
        ],
      ),
      body: StreamBuilder<List<Is>>(
        stream: _isler,
        builder: (context, snap) {
          if (snap.hasError) {
            return BosListe(
                Icons.cloud_off, 'İşler yüklenemedi: ${snap.error}');
          }
          final isler = snap.data;
          return switch (_sekme) {
            0 => _anaSayfa(isler ?? const []),
            1 => isler == null
                ? const Center(child: CircularProgressIndicator())
                : _randevular(isler),
            2 => _ilanlar(),
            _ => _hesabim(isler ?? const []),
          };
        },
      ),
    );
  }

  Widget _anaSayfa(List<Is> isler) {
    final aktif = isler.where((i) => i.durum.acik).toList()
      ..sort((a, b) => a.randevu.compareTo(b.randevu));
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        KarsilamaKarti(
          baslik: 'Merhaba ${widget.ben.ad.split(' ').first}',
          alt: 'Evde ne bozuldu? Türünü seç, ustan gelsin.',
        ),
        if (aktif.isNotEmpty) ...[
          BolumBasligi('Yaklaşan randevu',
              dugme: 'Tümü', onTap: () => setState(() => _sekme = 1)),
          IsKarti(
            is_: aktif.first,
            altBaslik: '${aktif.first.ustaAdi} · ${aktif.first.ilce}',
            onTap: () => _isAc(aktif.first),
          ),
        ],
        const BolumBasligi('Ne için usta lazım?'),
        _turKisayollari(context),
        _oneCikanlar(),
        const BolumBasligi('Nasıl çalışır?'),
        Kutu(children: [
          _adim('1', 'Arızayı seç', 'Ortalama fiyatı baştan görürsün.'),
          _adim('2', 'Gün ve saat seç', 'O saatte boş olan usta önerilir.'),
          _adim('3', 'Usta gelsin', 'Ödemeyi iş bitince elden yaparsın.'),
        ]),
      ],
    );
  }

  Widget _adim(String no, String baslik, String metin) => ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 15,
          backgroundColor: nane,
          child: Text(no,
              style: const TextStyle(
                  fontSize: 13.5, color: anaRenk, fontWeight: FontWeight.w800)),
        ),
        title: Text(baslik,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle:
            Text(metin, style: const TextStyle(fontSize: 12.5, color: soluk)),
      );

  // Puanı en yüksek ustalar, yana kaydırılır
  Widget _oneCikanlar() {
    return StreamBuilder<List<Usta>>(
      stream: _ustalar,
      builder: (context, snap) {
        final l = [
          for (final u in snap.data ?? const <Usta>[])
            if (u.calisabilir && u.puanSayisi > 0 && u.uzmanliklar.isNotEmpty) u
        ]..sort((a, b) => b.puan.compareTo(a.puan));
        if (l.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BolumBasligi('En yüksek puanlı ustalar'),
            SizedBox(
              height: 164,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [for (final u in l.take(6)) _ustaKutusu(u)],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _ustaKutusu(Usta u) => SizedBox(
        width: 146,
        child: Card(
          margin: const EdgeInsets.only(right: 10, top: 4, bottom: 4),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _ac(UstaDetayEkrani(usta: u, musteri: widget.ben)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UstaRozeti(u.ad, boyut: 40),
                  const Spacer(),
                  Text(u.ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                      u.uzmanliklar
                          .map((id) => turBul(id).ad.split(' / ').first)
                          .join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12,
                          color: soluk,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(children: [
                    const Icon(Icons.star, size: 15, color: yildizRengi),
                    const SizedBox(width: 4),
                    Flexible(
                        child: Text(
                            '${u.puan.toStringAsFixed(1).replaceAll('.', ',')} (${u.puanSayisi})',
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis)),
                  ]),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _randevular(List<Is> isler) {
    final aktif = isler.where((i) => i.durum.acik).toList()
      ..sort((a, b) => a.randevu.compareTo(b.randevu));
    final gecmis = isler.where((i) => !i.durum.acik).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        KarsilamaKarti(
          baslik: aktif.isEmpty
              ? 'Randevun yok'
              : '${aktif.length} yaklaşan randevu',
          alt: aktif.isEmpty
              ? '"Usta çağır" ile gün ve saat seç.'
              : 'Sıradaki: ${randevuYaz(aktif.first.randevu)}',
          gorsel: 'takvim',
        ),
        for (final (ad, l) in [('Yaklaşan', aktif), ('Geçmiş', gecmis)])
          if (l.isNotEmpty) ...[
            BolumBasligi(ad),
            for (final i in l)
              IsKarti(
                is_: i,
                altBaslik: '${i.ustaAdi} · ${i.ilce}',
                onTap: () => _isAc(i),
              ),
          ],
      ],
    );
  }

  Widget _ilanlar() {
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        const KarsilamaKarti(
          baslik: 'İşini duyur',
          alt: 'İlan ver, uygun usta seni arasın.',
          gorsel: 'ilan',
        ),
        Kutu(children: [
          ListTile(
            leading: const IkonKutusu(Icons.storefront),
            title: const Text('Usta ilanları',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            subtitle: const Text('Ustaların verdiği hizmetlere bak',
                style: TextStyle(fontSize: 12.5, color: soluk)),
            trailing: const Icon(Icons.chevron_right, color: soluk),
            onTap: () => _ac(UstaIlanlariEkrani(ben: widget.ben)),
          ),
        ]),
        const BolumBasligi('İlanlarım'),
        StreamBuilder<List<Ilan>>(
          stream: _ilanlarim,
          builder: (context, snap) {
            final l = snap.data ?? const <Ilan>[];
            if (l.isEmpty) {
              return const Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                child:
                    Text('Henüz ilanın yok.', style: TextStyle(color: soluk)),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final i in l)
                  IlanKarti(
                    ilan: i,
                    altBilgi: i.ustlenildi ? ustlenenBilgisi(i) : null,
                    eylemler: sahipEylemleri(context, i),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _hesabim(List<Is> isler) {
    final b = widget.ben;
    final biten = isler.where((i) => i.durum == IsDurumu.tamamlandi);
    final harcama = biten.fold<int>(0, (t, i) => t + i.ucretKurus);
    Widget bilgi(IconData ikon, String ad, String deger) => ListTile(
          dense: true,
          leading: Icon(ikon, color: anaRenk, size: 22),
          title: Text(ad, style: const TextStyle(fontSize: 12, color: soluk)),
          subtitle: Text(deger,
              style: const TextStyle(
                  fontSize: 14, color: murekkep, fontWeight: FontWeight.w700)),
        );
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            UstaRozeti(b.ad, boyut: 60),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.ad,
                      style: const TextStyle(
                          fontSize: 19,
                          letterSpacing: -0.3,
                          fontWeight: FontWeight.w800)),
                  Text(b.rol.ad, style: const TextStyle(color: soluk)),
                ],
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            SayiKutusu('Randevu', '${isler.length}', murekkep),
            SayiKutusu('Biten iş', '${biten.length}', murekkep),
            SayiKutusu('Harcama', paraYaz(harcama), anaRenk),
          ]),
        ),
        const SizedBox(height: 8),
        Kutu(children: [
          bilgi(Icons.phone_outlined, 'Telefon', b.telefon),
          bilgi(Icons.mail_outline, 'E-posta', b.eposta),
        ]),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OutlinedButton.icon(
            onPressed: ServisScope.of(context).cikisYap,
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış yap'),
          ),
        ),
      ],
    );
  }

  // Arıza türleri: iki sıra, dörder kutu
  Widget _turKisayollari(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(
        builder: (context, kisit) => Wrap(
          children: [
            for (final t in arizaTurleri)
              SizedBox(
                width: kisit.maxWidth / 4,
                height: 94,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Material(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: cizgi)),
                    child: InkWell(
                      onTap: () =>
                          _ac(YeniTalepEkrani(ben: widget.ben, ilkTur: t.id)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(t.ikon, color: t.renk, size: 28),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FittedBox(
                              child: Text(t.ad.split(' / ').first,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class YeniTalepEkrani extends StatefulWidget {
  const YeniTalepEkrani(
      {super.key,
      required this.ben,
      this.ilkTur,
      this.tercihUstaId,
      this.simdi});

  final Kullanici ben;
  final String? ilkTur;

  final String? tercihUstaId;

  final DateTime? simdi;

  @override
  State<YeniTalepEkrani> createState() => _YeniTalepEkraniState();
}

class _YeniTalepEkraniState extends State<YeniTalepEkrani> {
  final _form = GlobalKey<FormState>();
  late final _telefon = TextEditingController(text: widget.ben.telefon);
  final _adres = TextEditingController();
  final _aciklama = TextEditingController();
  String? _tur;
  String? _ilce;
  FiyatTahmini? _fiyat;

  DateTime? _gun;
  DateTime? _saat;

  List<Usta>? _uygunlar;
  int _ustaSira = 0;
  bool _gonderiliyor = false;

  DateTime get _simdi => widget.simdi ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.ilkTur != null) {
      _tur = widget.ilkTur;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fiyatGetir());
    }
  }

  @override
  void dispose() {
    _telefon.dispose();
    _adres.dispose();
    _aciklama.dispose();
    super.dispose();
  }

  Future<void> _fiyatGetir() async {
    final tur = _tur;
    if (tur == null) return;
    TurIstatistigi? ist;
    try {
      ist = await ServisScope.of(context).istatistik(tur);
    } catch (_) {
      ist = null;
    }
    if (!mounted || _tur != tur) return;
    setState(() => _fiyat = fiyatTahmini(turBul(tur), ist));
  }

  void _turSec(String id) {
    setState(() {
      _tur = id;
      _fiyat = null;
      _uygunlar = null;
      _saat = null;
    });
    _fiyatGetir();
  }

  Future<void> _saatSec(DateTime saat) async {
    setState(() {
      _saat = saat;
      _uygunlar = null;
      _ustaSira = 0;
    });
    final servis = ServisScope.of(context);
    try {
      final hepsi = await servis.ustalar().first;
      final adaylar = [
        for (final u in hepsi)
          if (u.calisabilir && u.bakar(_tur!)) u,
      ];
      final dolu = await servis.doluUstalar(saat, adaylar.map((u) => u.uid));
      if (!mounted || _saat != saat) return;
      final uygun = uygunUstalar(adaylar, _tur!, dolu);
      final tercih = widget.tercihUstaId;
      if (tercih != null) {
        final i = uygun.indexWhere((u) => u.uid == tercih);
        if (i > 0) uygun.insert(0, uygun.removeAt(i));
      }
      setState(() => _uygunlar = uygun);
    } catch (e) {
      if (!mounted) return;
      setState(() => _uygunlar = const []);
      mesajGoster(context, e);
    }
  }

  Future<void> _onayla() async {
    if (!_form.currentState!.validate()) return;
    final uygun = _uygunlar;
    if (_tur == null || _saat == null || uygun == null || uygun.isEmpty) return;
    final usta = uygun[_ustaSira % uygun.length];
    final fiyat = _fiyat ?? fiyatTahmini(turBul(_tur!), null);
    setState(() => _gonderiliyor = true);
    final servis = ServisScope.of(context);
    final ok = await dene(context, () async {
      await servis.isOlustur(Is(
        id: '',
        musteriId: widget.ben.uid,
        musteriAdi: widget.ben.ad,
        telefon: _telefon.text.trim(),
        ilce: _ilce!,
        adres: _adres.text.trim(),
        turId: _tur!,
        aciklama: _aciklama.text.trim(),
        randevu: _saat!,
        ustaId: usta.uid,
        ustaAdi: usta.ad,
        durum: IsDurumu.bekliyor,
        tahminEnAz: fiyat.enAz,
        tahminEnCok: fiyat.enCok,
        olusturma: _simdi,
      ));
    });
    if (!mounted) return;
    setState(() => _gonderiliyor = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Randevu talebiniz ${usta.ad} ustaya iletildi.'),
      ));
    } else {
      _saatSec(_saat!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usta çağır')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _baslik('1', 'Arıza ne?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in arizaTurleri)
                  ChoiceChip(
                    avatar: Icon(t.ikon, size: 18, color: t.renk),
                    label: Text(t.ad),
                    selected: _tur == t.id,
                    onSelected: (_) => _turSec(t.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _aciklama,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Arızayı kısaca anlatın',
                hintText: 'Örn. Kombi su akıtıyor, basınç düşüyor.',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v ?? '').trim().length < 5 ? 'Arızayı kısaca anlatın' : null,
            ),
            if (_tur != null) ...[
              const SizedBox(height: 12),
              _fiyatKarti(),
            ],
            const SizedBox(height: 20),
            _baslik('2', 'Adres'),
            DropdownButtonFormField<String>(
              value: _ilce,
              isExpanded: true,
              decoration: const InputDecoration(
                  labelText: 'İlçe (İstanbul)',
                  prefixIcon: Icon(Icons.location_city)),
              items: [
                for (final i in istanbulIlceleri)
                  DropdownMenuItem(value: i, child: Text(i)),
              ],
              onChanged: (v) => setState(() => _ilce = v),
              validator: (v) => v == null ? 'İlçe seçin' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _adres,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Açık adres',
                hintText: 'Mahalle, cadde, no, daire',
                prefixIcon: Icon(Icons.home),
              ),
              validator: (v) =>
                  (v ?? '').trim().length < 8 ? 'Açık adresi yazın' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefon,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Ustanın arayacağı telefon',
                  prefixIcon: Icon(Icons.phone)),
              validator: (v) =>
                  (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10
                      ? 'Telefon numarası yazın'
                      : null,
            ),
            const SizedBox(height: 20),
            _baslik('3', 'Ne zaman gelsin?'),
            if (_tur == null)
              const Text('Önce arıza türünü seçin.',
                  style: TextStyle(color: soluk))
            else
              _gunSaatSecimi(),
            if (_saat != null) ...[
              const SizedBox(height: 20),
              _baslik('4', 'Size önerdiğimiz usta'),
              _ustaKarti(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _baslik(String no, String metin) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: ikinciRenk,
            child: Text(no,
                style: const TextStyle(
                    color: murekkep,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(metin,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ]),
      );

  Widget _fiyatKarti() {
    final tur = turBul(_tur!);
    final f = _fiyat;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: nane,
        borderRadius: BorderRadius.circular(16),
      ),
      child: f == null
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TurIkonu(tur, boyut: 48),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ortalama fiyat',
                          style: TextStyle(fontSize: 13, color: soluk)),
                      Text(paraYaz(f.ortalama),
                          style: const TextStyle(
                              fontSize: 26,
                              color: anaRenk,
                              fontWeight: FontWeight.w800)),
                      Text(
                        '${paraYaz(f.enAz)} – ${paraYaz(f.enCok)} arası. '
                        '${f.isSayisi > 0 ? "Son ${f.isSayisi} işe göre." : "İşçilik dahil yaklaşık fiyat."} '
                        'Kesin ücreti usta yerinde söyler, ödeme elden yapılır.',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _gunSaatSecimi() {
    final gunler = secilebilirGunler(_simdi);
    final gun = _gun ?? gunler.first;
    final saatler = gununSaatleri(gun, _simdi);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final g in gunler)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(gunYaz(g)),
                    selected: g == gun,
                    onSelected: (_) => setState(() {
                      _gun = g;
                      _saat = null;
                      _uygunlar = null;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in saatler)
              ChoiceChip(
                avatar: const Icon(Icons.schedule, size: 16),
                label: Text(
                    '${saatYaz(s)}–${saatYaz(s.add(const Duration(hours: 2)))}'),
                selected: s == _saat,
                onSelected: (_) => _saatSec(s),
              ),
          ],
        ),
      ],
    );
  }

  Widget _ustaKarti() {
    final uygun = _uygunlar;
    if (uygun == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (uygun.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: IsDurumu.reddedildi.renk.withAlpha(20),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
                'Bu saatte bu iş için boş usta yok. Başka bir saat seçebilir '
                'ya da ilan verebilirsiniz; uygun olan usta ilanınızı üstlenir.'),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => IlanFormuEkrani(
                    ben: widget.ben,
                    tur: IlanTuru.musteri,
                    ilkTur: _tur,
                    ilkAciklama: _aciklama.text.trim(),
                    ilkIlce: _ilce,
                  ),
                ),
              ),
              icon: const Icon(Icons.campaign),
              label: const Text('Bunun yerine ilan ver'),
            ),
          ],
        ),
      );
    }
    final usta = uygun[_ustaSira % uygun.length];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => UstaDetayEkrani(usta: usta))),
            trailing: const Icon(Icons.chevron_right, color: soluk),
            leading: UstaRozeti(usta.ad),
            title: Text(usta.ad,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(children: [
                  Yildizlar(usta.puan),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                        usta.puanSayisi == 0
                            ? 'Yeni usta'
                            : '${usta.puan.toStringAsFixed(1)} (${usta.puanSayisi})',
                        overflow: TextOverflow.ellipsis),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(randevuYaz(_saat!)),
              ],
            ),
          ),
        ),
        if (uygun.length > 1)
          TextButton.icon(
            onPressed: () => setState(() => _ustaSira++),
            icon: const Icon(Icons.swap_horiz),
            label: Text('Başka usta göster (${uygun.length} uygun)'),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _gonderiliyor ? null : _onayla,
          icon: _gonderiliyor
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.check_circle),
          label: Text('${usta.ad} ile randevu al'),
        ),
        const SizedBox(height: 6),
        const Text(
          'Usta talebi onaylayınca durum "Randevu onaylandı" olur.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: soluk),
        ),
      ],
    );
  }
}
