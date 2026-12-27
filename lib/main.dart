import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'ekranlar/genis_ekran.dart';
import 'ekranlar/giris.dart';
import 'ekranlar/musteri.dart';
import 'ekranlar/usta.dart';
import 'ekranlar/yonetici.dart';
import 'firebase_ayarlari.dart';
import 'models/modeller.dart';
import 'servis/bellek_servis.dart';
import 'servis/firebase_servis.dart';
import 'servis/servis.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  Intl.defaultLocale = 'tr_TR';

  Servis servis;
  if (firebaseHazir) {
    await Firebase.initializeApp(
        options: firebaseAyarlari.copyWith(
            apiKey: RegExp(r'AIza[0-9A-Za-z_-]{35}')
                    .firstMatch(firebaseApiKey)
                    ?.group(0) ??
                firebaseApiKey.trim()));
    servis = FirebaseServis();
  } else {
    final bellek = BellekServis();
    await bellek.denemeVerisiYukle();
    servis = bellek;
  }
  runApp(UstaCagirUygulamasi(servis: servis));
}

class UstaCagirUygulamasi extends StatefulWidget {
  const UstaCagirUygulamasi({super.key, required this.servis});

  final Servis servis;

  @override
  State<UstaCagirUygulamasi> createState() => _UstaCagirUygulamasiState();
}

class _UstaCagirUygulamasiState extends State<UstaCagirUygulamasi> {
  late Servis _aktif = widget.servis;
  BellekServis? _demo;

  Future<void> _demoGir(Rol rol) async {
    var hedef = _aktif;
    if (!hedef.denemeModu) {
      var demo = _demo;
      if (demo == null) {
        demo = BellekServis();
        await demo.denemeVerisiYukle();
        _demo = demo;
      }
      hedef = demo;
    }
    await hedef.girisYap(
        BellekServis.denemeHesaplari[rol]!, BellekServis.denemeSifresi);
    if (mounted && !identical(hedef, _aktif)) {
      setState(() => _aktif = hedef);
    }
  }

  Future<void> _gercegeDon() async {
    await _demo?.cikisYap();
    if (mounted) setState(() => _aktif = widget.servis);
  }

  @override
  Widget build(BuildContext context) {
    final gercekVar = !widget.servis.denemeModu;
    return UygulamaKontrol(
      demoGir: _demoGir,
      gercegeDon:
          gercekVar && !identical(_aktif, widget.servis) ? _gercegeDon : null,
      child: ServisScope(
        servis: _aktif,
        child: MaterialApp(
          title: 'UstaNet',
          debugShowCheckedModeBanner: false,
          locale: const Locale('tr', 'TR'),
          supportedLocales: const [Locale('tr', 'TR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: uygulamaTemasi(),
          themeMode: ThemeMode.light,
          builder: (context, child) => GenisEkran(child: child!),
          home: OturumKapisi(key: ObjectKey(_aktif)),
        ),
      ),
    );
  }
}

class OturumKapisi extends StatefulWidget {
  const OturumKapisi({super.key});

  @override
  State<OturumKapisi> createState() => _OturumKapisiState();
}

class _OturumKapisiState extends State<OturumKapisi> {
  Stream<Oturum?>? _oturum;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _oturum ??= ServisScope.of(context).oturum();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Oturum?>(
      stream: _oturum,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final o = snap.data;
        if (o == null) return const GirisEkrani();
        final ben = o.profil;
        if (ben == null) {
          return Scaffold(
            body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                const Text('Hesabınız hazırlanıyor…'),
                TextButton(
                  onPressed: ServisScope.of(context).cikisYap,
                  child: const Text('Çıkış yap'),
                ),
              ]),
            ),
          );
        }
        return switch (ben.rol) {
          Rol.musteri => MusteriAnaEkrani(key: ValueKey(ben.uid), ben: ben),
          Rol.usta => UstaAnaEkrani(key: ValueKey(ben.uid), ben: ben),
          Rol.yonetici => YoneticiAnaEkrani(key: ValueKey(ben.uid), ben: ben),
        };
      },
    );
  }
}
