import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../tema.dart';
import '../utils/para.dart';
import '../utils/tarih.dart';
import 'is_detay.dart';
import 'ortak.dart';

// Ustanın daha önce iş yaptığı müşteriler, işlerden çıkarılır
class MusterilerimEkrani extends StatelessWidget {
  const MusterilerimEkrani(
      {super.key, required this.kaynak, required this.simdi});

  final Stream<List<Is>> kaynak;
  final DateTime simdi;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Müşterilerim')),
      body: StreamBuilder<List<Is>>(
        stream: kaynak,
        builder: (context, snap) {
          final isler = snap.data;
          if (isler == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final gruplar = <String, List<Is>>{};
          for (final i in isler) {
            (gruplar[i.musteriId] ??= []).add(i);
          }
          if (gruplar.isEmpty) {
            return const BosListe(Icons.group_outlined,
                'İlk işinizden sonra müşterileriniz burada listelenir.');
          }
          final liste = gruplar.values.toList()
            ..sort((a, b) => b.length.compareTo(a.length));
          return ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            children: [
              Kutu(children: [for (final g in liste) _satir(context, g)]),
            ],
          );
        },
      ),
    );
  }

  Widget _satir(BuildContext context, List<Is> g) {
    final toplam = g
        .where((i) => i.durum == IsDurumu.tamamlandi)
        .fold<int>(0, (t, i) => t + i.ucretKurus);
    return ExpansionTile(
      shape: const Border(),
      leading: UstaRozeti(g.first.musteriAdi, boyut: 42),
      title: Text(g.first.musteriAdi,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
      subtitle: Text('${g.first.telefon} · ${g.first.ilce}',
          style: const TextStyle(
              fontSize: 12.5, color: soluk, fontWeight: FontWeight.w600)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(paraYaz(toplam),
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          Text('${g.length} iş',
              style: const TextStyle(fontSize: 12, color: soluk)),
        ],
      ),
      children: [
        for (final i in g)
          ListTile(
            dense: true,
            leading: Icon(i.tur.ikon, color: i.tur.renk, size: 20),
            title: Text(i.aciklama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5)),
            subtitle: Text('${tarihYaz(i.randevu)} · ${i.durum.ad}',
                style: const TextStyle(fontSize: 12, color: soluk)),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      IsDetayEkrani(isId: i.id, kaynak: kaynak, rol: Rol.usta)),
            ),
          ),
      ],
    );
  }
}
