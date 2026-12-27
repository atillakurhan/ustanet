import 'package:flutter/material.dart';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/tarih.dart';
import 'butce.dart';
import 'degerlendirme.dart';
import 'ilanlar.dart';
import 'is_detay.dart';
import 'mesajlar.dart';
import 'notlar.dart';
import 'ortak.dart';
import 'usta_panel.dart';

class UstaAnaEkrani extends StatefulWidget {
  const UstaAnaEkrani({super.key, required this.ben, this.simdi});

  final Kullanici ben;
  final DateTime? simdi;

  @override
  State<UstaAnaEkrani> createState() => _UstaAnaEkraniState();
}

class _UstaAnaEkraniState extends State<UstaAnaEkrani> {
  late Stream<List<Is>> _isler;
  late Stream<List<Usta>> _ustalar;
  late Stream<UstaDefteri> _defter;
  int _sekme = 0;
  int _bolum = 0;
  String _sonPuanImzasi = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = ServisScope.of(context);
    _isler = sonDegerli(s.ustaIsleri(widget.ben.uid));
    _ustalar = sonDegerli(s.ustalar());
    _defter = sonDegerli(s.defter(widget.ben.uid));
  }

  void _puaniGuncelle(Usta ben, List<Is> isler) {
    final (ort, adet) = puanHesapla(isler);
    final imza = '$ort/$adet';
    if (imza == _sonPuanImzasi) return;
    _sonPuanImzasi = imza;
    if (ben.puan == ort && ben.puanSayisi == adet) return;
    ServisScope.of(context)
        .ustaKaydet(ben.copyWith(puan: ort, puanSayisi: adet))
        .catchError((Object _) {});
  }

  static const _basliklar = [
    'Usta paneli',
    'İşlerim',
    'Bütçe',
    'Notlarım',
    'İlanlar'
  ];

  @override
  Widget build(BuildContext context) {
    final servis = ServisScope.of(context);
    final simdi = widget.simdi ?? DateTime.now();
    return StreamBuilder<List<Usta>>(
      stream: _ustalar,
      builder: (context, ustaSnap) {
        final ben =
            ustaSnap.data?.where((u) => u.uid == widget.ben.uid).firstOrNull;
        if (ustaSnap.data == null) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (ben == null || !ben.onayli) {
          return Scaffold(
            appBar: AppBar(title: const Text('Usta paneli'), actions: [
              IconButton(
                  tooltip: 'Çıkış',
                  onPressed: servis.cikisYap,
                  icon: const Icon(Icons.logout)),
            ]),
            body: const BosListe(Icons.hourglass_top,
                'Hesabınız yönetici onayı bekliyor.\nOnaylanınca işler burada görünecek.'),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(_basliklar[_sekme]),
            actions: [
              MesajDugmesi(ben: widget.ben),
              IconButton(
                tooltip: 'Profilim',
                icon: const Icon(Icons.manage_accounts_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => UstaProfilEkrani(usta: ben)),
                ),
              ),
              IconButton(
                  tooltip: 'Çıkış',
                  onPressed: servis.cikisYap,
                  icon: const Icon(Icons.logout)),
            ],
          ),
          floatingActionButton: switch (_sekme) {
            2 => FloatingActionButton.extended(
                onPressed: () => hareketFormu(context, ben.uid, simdi),
                icon: const Icon(Icons.add),
                label: const Text('Hareket ekle'),
              ),
            3 => FloatingActionButton.extended(
                onPressed: () => notAc(context, ben.uid, simdi),
                icon: const Icon(Icons.add),
                label: const Text('Not ekle'),
              ),
            _ => null,
          },
          bottomNavigationBar: NavigationBar(
            selectedIndex: _sekme,
            onDestinationSelected: (i) => setState(() => _sekme = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Panel'),
              NavigationDestination(
                  icon: Icon(Icons.handyman_outlined),
                  selectedIcon: Icon(Icons.handyman),
                  label: 'İşler'),
              NavigationDestination(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  selectedIcon: Icon(Icons.account_balance_wallet),
                  label: 'Bütçe'),
              NavigationDestination(
                  icon: Icon(Icons.sticky_note_2_outlined),
                  selectedIcon: Icon(Icons.sticky_note_2),
                  label: 'Notlar'),
              NavigationDestination(
                  icon: Icon(Icons.campaign_outlined),
                  selectedIcon: Icon(Icons.campaign),
                  label: 'İlanlar'),
            ],
          ),
          body: _sekme == 4
              ? UstaIlanSekmesi(ben: widget.ben, usta: ben)
              : StreamBuilder<List<Is>>(
                  stream: _isler,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return BosListe(
                          Icons.cloud_off, 'İşler yüklenemedi: ${snap.error}');
                    }
                    final isler = snap.data;
                    if (isler == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _puaniGuncelle(ben, isler);
                    });
                    return StreamBuilder<UstaDefteri>(
                      stream: _defter,
                      builder: (context, d) => _govde(
                          ben, isler, d.data ?? const UstaDefteri(), simdi),
                    );
                  },
                ),
        );
      },
    );
  }

  Widget _govde(Usta ben, List<Is> isler, UstaDefteri defter, DateTime simdi) =>
      switch (_sekme) {
        0 => UstaPaneli(
            ben: ben,
            isler: isler,
            defter: defter,
            isAkisi: _isler,
            simdi: simdi,
            sekmeAc: (s, {int bolum = 0}) => setState(() {
              _sekme = s;
              _bolum = bolum;
            }),
          ),
        1 => _islerim(isler, simdi),
        2 => ButceSekmesi(
            uid: ben.uid,
            isler: isler,
            defter: defter,
            isAkisi: _isler,
            simdi: simdi,
          ),
        _ => NotlarSekmesi(
            uid: ben.uid,
            isler: isler,
            defter: defter,
            simdi: simdi,
          ),
      };

  Widget _islerim(List<Is> isler, DateTime simdi) {
    final yeni = isler.where((i) => i.durum == IsDurumu.bekliyor).toList()
      ..sort((a, b) => a.randevu.compareTo(b.randevu));
    final planli = isler
        .where((i) => i.durum == IsDurumu.kabul || i.durum == IsDurumu.basladi)
        .toList()
      ..sort((a, b) => a.randevu.compareTo(b.randevu));
    final biten = isler.where((i) => !i.durum.acik).toList();
    final secili = [yeni, planli, biten][_bolum];

    // Randevular güne, biten işler aya göre gruplanır
    String grup(Is i) =>
        _bolum == 2 ? ayYaz(i.randevu) : yakinGunYaz(i.randevu, simdi);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 0, label: Text('Yeni (${yeni.length})')),
              ButtonSegment(
                  value: 1, label: Text('Randevu (${planli.length})')),
              ButtonSegment(value: 2, label: Text('Biten (${biten.length})')),
            ],
            selected: {_bolum},
            onSelectionChanged: (s) => setState(() => _bolum = s.first),
          ),
        ),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (secili.isEmpty)
              KarsilamaKarti(
                baslik: 'Burası boş',
                alt: const [
                  'Onay bekleyen yeni talep yok.',
                  'Yaklaşan randevunuz yok.',
                  'Henüz biten iş yok.'
                ][_bolum],
                gorsel: 'takvim',
              ),
            for (final (n, i) in secili.indexed) ...[
              if (n == 0 || grup(secili[n - 1]) != grup(i))
                BolumBasligi(grup(i)),
              IsKarti(
                is_: i,
                altBaslik: '${i.musteriAdi} · ${i.ilce}',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => IsDetayEkrani(
                        isId: i.id, kaynak: _isler, rol: Rol.usta),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ]);
  }
}

class UstaProfilEkrani extends StatefulWidget {
  const UstaProfilEkrani(
      {super.key, required this.usta, this.yonetici = false});

  final Usta usta;

  final bool yonetici;

  @override
  State<UstaProfilEkrani> createState() => _UstaProfilEkraniState();
}

class _UstaProfilEkraniState extends State<UstaProfilEkrani> {
  late final Set<String> _uz = {...widget.usta.uzmanliklar};
  late bool _aktif = widget.usta.aktif;
  late bool _onayli = widget.usta.onayli;

  @override
  Widget build(BuildContext context) {
    final u = widget.usta;
    return Scaffold(
      appBar: AppBar(title: Text(widget.yonetici ? u.ad : 'Profilim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: UstaRozeti(u.ad),
            title: Text(u.ad),
            subtitle: Text(u.telefon),
            trailing: u.puanSayisi == 0 ? null : Yildizlar(u.puan),
          ),
          ListTile(
            leading: const Icon(Icons.reviews_outlined, color: anaRenk),
            title: const Text('Değerlendirmeler'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      UstaDetayEkrani(usta: u, benim: !widget.yonetici)),
            ),
          ),
          if (widget.yonetici)
            SwitchListTile(
              value: _onayli,
              onChanged: (v) => setState(() => _onayli = v),
              title: const Text('Onaylı usta'),
              subtitle: const Text('Onaylı ustalara müşteri talebi gelir.'),
            ),
          SwitchListTile(
            value: _aktif,
            onChanged: (v) => setState(() => _aktif = v),
            title: const Text('Yeni iş alıyor'),
            subtitle:
                const Text('Kapalıyken müşterilere önerilmez (izin, tatil).'),
          ),
          const SizedBox(height: 8),
          const Text('Uzmanlıklar',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final t in arizaTurleri)
                FilterChip(
                  avatar: Icon(t.ikon, size: 18, color: t.renk),
                  label: Text(t.ad),
                  selected: _uz.contains(t.id),
                  onSelected: (s) =>
                      setState(() => s ? _uz.add(t.id) : _uz.remove(t.id)),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () async {
              final ok = await dene(
                context,
                () => ServisScope.of(context).ustaKaydet(u.copyWith(
                  uzmanliklar: _uz.toList(),
                  aktif: _aktif,
                  onayli: _onayli,
                )),
              );
              if (ok && context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.save),
            label: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
