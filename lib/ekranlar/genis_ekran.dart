import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../tema.dart';

// Uygulama telefon için tasarlandı. Bilgisayar tarayıcısında ekrana yayılmak
// yerine ortada bir telefon çerçevesi içinde açılır, yanında kısa tanıtım olur.
class GenisEkran extends StatelessWidget {
  const GenisEkran({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ekran = MediaQuery.sizeOf(context);
    if (!kIsWeb || ekran.width < 600) return child;

    final boy = (ekran.height - 48).clamp(480.0, 860.0);
    final en = (boy * 0.48).clamp(360.0, 412.0);
    final telefon = Container(
      width: en + 20,
      height: boy,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: murekkep,
        borderRadius: BorderRadius.circular(44),
        boxShadow: const [
          BoxShadow(
              color: Color(0x40172F2D), blurRadius: 48, offset: Offset(0, 22)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: Size(en, boy - 20),
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
          ),
          child: child,
        ),
      ),
    );

    return Material(
      color: nane,
      child: Center(
        child: ekran.width < 960
            ? telefon
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 400, child: _Tanitim()),
                  const SizedBox(width: 72),
                  telefon,
                ],
              ),
      ),
    );
  }
}

class _Tanitim extends StatelessWidget {
  const _Tanitim();

  @override
  Widget build(BuildContext context) {
    Widget madde(IconData ikon, String metin) => Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(children: [
            Icon(ikon, color: anaRenk, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Text(metin,
                  style: const TextStyle(
                      fontSize: 16, height: 1.4, fontWeight: FontWeight.w600)),
            ),
          ]),
        );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('UstaNet',
            style: TextStyle(
                fontSize: 52,
                height: 1.1,
                letterSpacing: -1.8,
                color: anaRenk,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Text('Evde bir şey mi bozuldu? Fiyatı gör, saati seç, usta gelsin.',
            style: TextStyle(fontSize: 19, height: 1.45, color: murekkep)),
        const SizedBox(height: 14),
        madde(Icons.event_available, 'Müşteri fiyatı baştan görür, randevu alır.'),
        madde(Icons.sell_outlined, 'Usta teklif verir, müşteriyle yazışır.'),
        madde(Icons.account_balance_wallet_outlined,
            'Bütçe, notlar ve randevular tek yerde durur.'),
        const SizedBox(height: 28),
        const Text(
            'Denemek için hesap açman gerekmiyor: giriş ekranında aşağı in, '
            'müşteri, usta ya da yönetici olarak gir.',
            style: TextStyle(fontSize: 14, height: 1.5, color: soluk)),
      ],
    );
  }
}
