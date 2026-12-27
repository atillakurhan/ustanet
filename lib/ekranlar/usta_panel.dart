import 'package:flutter/material.dart';

import '../models/defter.dart';
import '../models/modeller.dart';
import '../tema.dart';
import '../utils/tarih.dart';
import 'butce.dart';
import 'degerlendirme.dart';
import 'is_detay.dart';
import 'musterilerim.dart';
import 'notlar.dart';
import 'ortak.dart';

// Ustanın açılış ekranı: ay özeti, kısayollar, sıradaki iş ve bekleyenler
class UstaPaneli extends StatelessWidget {
  const UstaPaneli({
    super.key,
    required this.ben,
    required this.isler,
    required this.defter,
    required this.isAkisi,
    required this.simdi,
    required this.sekmeAc,
  });

  final Usta ben;
  final List<Is> isler;
  final UstaDefteri defter;
  final Stream<List<Is>> isAkisi;
  final DateTime simdi;
  final void Function(int sekme, {int bolum}) sekmeAc;

  void _isAc(BuildContext context, Is i) => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                IsDetayEkrani(isId: i.id, kaynak: isAkisi, rol: Rol.usta)),
      );

  @override
  Widget build(BuildContext context) {
    final yeniler = isler.where((i) => i.durum == IsDurumu.bekliyor).toList()
      ..sort((a, b) => a.randevu.compareTo(b.randevu));
    final planli = isler
        .where((i) => i.durum == IsDurumu.kabul || i.durum == IsDurumu.basladi)
        .toList()
      ..sort((a, b) => a.durum == b.durum
          ? a.randevu.compareTo(b.randevu)
          : (a.durum == IsDurumu.basladi ? -1 : 1));
    final hatirlat = defter.notlar.where((n) => n.hatirlat != null).toList()
      ..sort((a, b) => a.hatirlat!.compareTo(b.hatirlat!));

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        KarsilamaKarti(
          baslik: 'Kolay gelsin,\n${ben.ad}',
          alt: ben.puanSayisi == 0
              ? 'Henüz puanınız yok'
              : '${ben.puan.toStringAsFixed(1).replaceAll('.', ',')} puan · ${ben.puanSayisi} değerlendirme',
          gorsel: 'puan',
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => UstaDetayEkrani(usta: ben, benim: true))),
        ),
        ButceKarti(
          ozet: ayOzeti(simdi, defter, isler),
          hedefKurus: defter.hedefKurus,
          onTap: () => sekmeAc(2),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
          child: Row(children: [
            _kisayol(Icons.remove_circle_outline, 'Gider ekle',
                () => hareketFormu(context, ben.uid, simdi)),
            _kisayol(Icons.edit_note, 'Not yaz',
                () => notAc(context, ben.uid, simdi)),
            _kisayol(
                Icons.group_outlined,
                'Müşteriler',
                () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => MusterilerimEkrani(
                            kaynak: isAkisi, simdi: simdi)))),
            _kisayol(
                Icons.event_outlined, 'Randevular', () => sekmeAc(1, bolum: 1)),
          ]),
        ),
        BolumBasligi('Sıradaki iş',
            dugme: planli.length > 1 ? 'Tümü (${planli.length})' : null,
            onTap: () => sekmeAc(1, bolum: 1)),
        if (planli.isEmpty)
          const KarsilamaKarti(
              baslik: 'Takvim boş',
              alt: 'Kabul ettiğin randevular burada görünür.',
              gorsel: 'takvim')
        else
          _siradaki(context, planli.first),
        BolumBasligi('Yeni talepler',
            dugme: yeniler.length > 2 ? 'Tümü (${yeniler.length})' : null,
            onTap: () => sekmeAc(1, bolum: 0)),
        if (yeniler.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text('Onay bekleyen talep yok.',
                style: TextStyle(color: soluk)),
          )
        else
          for (final i in yeniler.take(2))
            IsKarti(
              is_: i,
              altBaslik: '${i.musteriAdi} · ${i.ilce}',
              onTap: () => _isAc(context, i),
            ),
        if (hatirlat.isNotEmpty) ...[
          BolumBasligi('Hatırlatmalar',
              dugme: 'Notlar', onTap: () => sekmeAc(3)),
          Kutu(children: [
            for (final n in hatirlat.take(3))
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(14, 0, 10, 0),
                leading: IkonKutusu(Icons.alarm,
                    renk: n.hatirlat!.isBefore(simdi) ? giderRengi : anaRenk),
                title: Text(n.baslik.isEmpty ? 'Not' : n.baslik,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${yakinGunYaz(n.hatirlat!, simdi)}, ${saatYaz(n.hatirlat!)}'
                    '${n.maddeler.isEmpty ? '' : ' · ${n.tamamlanan}/${n.maddeler.length} tamam'}',
                    style: const TextStyle(
                        fontSize: 12.5,
                        color: soluk,
                        fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right, color: soluk),
                onTap: () => notAc(context, ben.uid, simdi, eski: n),
              ),
          ]),
        ],
      ],
    );
  }

  Widget _kisayol(IconData ikon, String ad, VoidCallback onTap) => Expanded(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: cizgi)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                child: Column(children: [
                  Icon(ikon, color: anaRenk, size: 24),
                  const SizedBox(height: 6),
                  FittedBox(
                    child: Text(ad,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _siradaki(BuildContext context, Is i) {
    final not = defter.isNotu(i.id);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _isAc(context, i),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 84,
                color: nane,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                        i.durum == IsDurumu.basladi
                            ? 'Şimdi'
                            : yakinGunYaz(i.randevu, simdi),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 12.5,
                            color: anaRenk,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(saatYaz(i.randevu),
                        style: const TextStyle(
                            fontSize: 20,
                            letterSpacing: -0.5,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(i.tur.ikon, size: 17, color: i.tur.renk),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('${i.tur.ad} · ${i.musteriAdi}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14.5, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                      const SizedBox(height: 5),
                      Text(i.aciklama,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, height: 1.35)),
                      const SizedBox(height: 7),
                      _satir(
                          Icons.location_on_outlined, '${i.adres}, ${i.ilce}'),
                      const SizedBox(height: 4),
                      _satir(Icons.phone_outlined, i.telefon),
                      if (not != null) ...[
                        const SizedBox(height: 4),
                        _satir(Icons.edit_note,
                            not.metin.isEmpty ? not.baslik : not.metin),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _satir(IconData ikon, String metin) => Row(children: [
        Icon(ikon, size: 15, color: soluk),
        const SizedBox(width: 6),
        Expanded(
          child: Text(metin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12.5, color: soluk, fontWeight: FontWeight.w600)),
        ),
      ]);
}
