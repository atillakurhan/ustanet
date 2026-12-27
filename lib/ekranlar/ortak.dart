import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../servis/servis.dart';
import '../tema.dart';
import '../utils/para.dart';
import '../utils/tarih.dart';

void mesajGoster(BuildContext context, Object hata) {
  final metin = hata is ServisHatasi ? hata.mesaj : 'Bir hata oluştu: $hata';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(metin)));
}

Future<bool> dene(BuildContext context, Future<void> Function() is_) async {
  try {
    await is_();
    return true;
  } catch (e) {
    if (context.mounted) mesajGoster(context, e);
    return false;
  }
}

class TurIkonu extends StatelessWidget {
  const TurIkonu(this.tur, {super.key, this.boyut = 44});

  final ArizaTuru tur;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        color: tur.renk.withAlpha(36),
        borderRadius: BorderRadius.circular(boyut * 0.28),
      ),
      child: Icon(tur.ikon, color: tur.renk, size: boyut * 0.52),
    );
  }
}

class DurumRozeti extends StatelessWidget {
  const DurumRozeti(this.durum, {super.key});

  final IsDurumu durum;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: durum.renk.withAlpha(30),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(durum.ikon, size: 14, color: durum.renk),
          const SizedBox(width: 4),
          Text(
            durum.ad,
            style: TextStyle(
                color: durum.renk, fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class IsKarti extends StatelessWidget {
  const IsKarti({
    super.key,
    required this.is_,
    required this.altBaslik,
    this.onTap,
  });

  final Is is_;
  final String altBaslik;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    const altYazi =
        TextStyle(fontSize: 12.5, color: soluk, fontWeight: FontWeight.w600);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              TurIkonu(is_.tur, boyut: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(is_.tur.ad,
                        style: tema.titleMedium?.copyWith(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(altBaslik,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: altYazi),
                    const SizedBox(height: 2),
                    Row(children: [
                      const Icon(Icons.event, size: 14, color: anaRenk),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(randevuYaz(is_.randevu),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: altYazi),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    DurumRozeti(is_.durum),
                  ],
                ),
              ),
              if (is_.ucretKurus > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(paraYaz(is_.ucretKurus),
                        style: tema.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    Text(is_.odendi ? 'Ödendi' : 'Ödenmedi',
                        style: TextStyle(
                            fontSize: 12,
                            color: is_.odendi
                                ? IsDurumu.tamamlandi.renk
                                : IsDurumu.reddedildi.renk)),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String randevuYaz(DateTime t) =>
    '${tarihYaz(t)}, ${saatYaz(t)}–${saatYaz(t.add(const Duration(hours: 2)))}';

class BilgiSatiri extends StatelessWidget {
  const BilgiSatiri(this.ikon, this.etiket, this.deger, {super.key});

  final IconData ikon;
  final String etiket;
  final String deger;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 20, color: anaRenk),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            child: Text(etiket,
                style: const TextStyle(color: soluk, fontSize: 13)),
          ),
          Expanded(child: Text(deger, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}

class BosListe extends StatelessWidget {
  const BosListe(this.ikon, this.metin, {super.key});

  final IconData ikon;
  final String metin;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration:
                  const BoxDecoration(color: nane, shape: BoxShape.circle),
              child: Icon(ikon, size: 38, color: anaRenk),
            ),
            const SizedBox(height: 14),
            Text(metin,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: soluk, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// Ekranın üstündeki selam kartı: solda yazı, sağda görsel.
class KarsilamaKarti extends StatelessWidget {
  const KarsilamaKarti({
    super.key,
    required this.baslik,
    required this.alt,
    this.gorsel = 'usta',
    this.onTap,
  });

  final String baslik;
  final String alt;
  final String gorsel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Nesneler ortada durur, karakter kartın altından çıkar
    final nesne = gorsel == 'takvim' || gorsel == 'ilan';
    final kart = Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      height: nesne ? 116 : 140,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: nane,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          Positioned(
            right: gorsel == 'usta' ? -44 : 14,
            top: nesne ? 20 : 14,
            bottom: nesne ? 20 : 0,
            child: Image.asset('assets/gorsel/$gorsel.png',
                fit: BoxFit.fitHeight, excludeFromSemantics: true),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 0, 12),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.56,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(baslik,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 20,
                          height: 1.2,
                          letterSpacing: -0.4,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(alt,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: soluk,
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return onTap == null ? kart : GestureDetector(onTap: onTap, child: kart);
  }
}

// Bölüm başlığı, istenirse sağında "Tümü" gibi bir bağlantı
class BolumBasligi extends StatelessWidget {
  const BolumBasligi(this.metin, {super.key, this.dugme, this.onTap});

  final String metin;
  final String? dugme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, dugme == null ? 18 : 8, 8, 6),
        child: Row(children: [
          Expanded(
            child: Text(metin,
                style: const TextStyle(
                    fontSize: 16,
                    letterSpacing: -0.2,
                    fontWeight: FontWeight.w800)),
          ),
          if (dugme != null) TextButton(onPressed: onTap, child: Text(dugme!)),
        ]),
      );
}

// Beyaz kutu: içindeki satırlar ince çizgiyle ayrılır
class Kutu extends StatelessWidget {
  const Kutu({super.key, required this.children, this.ic, this.cizgili = true});

  final List<Widget> children;
  final EdgeInsets? ic;
  final bool cizgili;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: ic ?? EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, c) in children.indexed) ...[
                if (cizgili && i > 0) const Divider(indent: 16, endIndent: 16),
                c,
              ],
            ],
          ),
        ),
      );
}

// Yuvarlak köşeli kare içinde ikon
class IkonKutusu extends StatelessWidget {
  const IkonKutusu(this.ikon,
      {super.key, this.renk = anaRenk, this.boyut = 40});

  final IconData ikon;
  final Color renk;
  final double boyut;

  @override
  Widget build(BuildContext context) => Container(
        width: boyut,
        height: boyut,
        decoration: BoxDecoration(
          color: renk.withAlpha(28),
          borderRadius: BorderRadius.circular(boyut * 0.28),
        ),
        child: Icon(ikon, color: renk, size: boyut * 0.52),
      );
}

// Ustanın adının baş harfini gösteren yuvarlak
class UstaRozeti extends StatelessWidget {
  const UstaRozeti(this.ad, {super.key, this.boyut = 52});

  final String ad;
  final double boyut;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: boyut / 2,
        backgroundColor: ikinciRenk,
        child: Text(ad.isEmpty ? '?' : ad.characters.first,
            style: TextStyle(
                fontSize: boyut * 0.42,
                color: murekkep,
                fontWeight: FontWeight.w800)),
      );
}

class SayiKutusu extends StatelessWidget {
  const SayiKutusu(this.etiket, this.deger, this.renk, {super.key});

  final String etiket;
  final String deger;
  final Color renk;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: cizgi),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(deger,
                  style: TextStyle(
                      color: renk,
                      fontSize: 19,
                      letterSpacing: -0.4,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 2),
            Text(etiket,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12, color: soluk, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class Yildizlar extends StatelessWidget {
  const Yildizlar(this.puan, {super.key, this.boyut = 16});

  final double puan;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            puan >= i
                ? Icons.star
                : (puan >= i - 0.5 ? Icons.star_half : Icons.star_border),
            size: boyut,
            color: yildizRengi,
          ),
      ],
    );
  }
}
