import 'package:flutter/material.dart';

import '../models/modeller.dart';
import '../servis/bellek_servis.dart';
import '../servis/servis.dart';
import '../tema.dart';
import 'ortak.dart';

class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _form = GlobalKey<FormState>();
  final _eposta = TextEditingController();
  final _sifre = TextEditingController();
  final _ad = TextEditingController();
  final _telefon = TextEditingController();
  bool _kayit = false;
  bool _bekle = false;
  bool _sifreGizli = true;
  Rol _rol = Rol.musteri;
  final Set<String> _uzmanliklar = {};

  @override
  void dispose() {
    _eposta.dispose();
    _sifre.dispose();
    _ad.dispose();
    _telefon.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (!_form.currentState!.validate()) return;
    if (_kayit && _rol == Rol.usta && _uzmanliklar.isEmpty) {
      mesajGoster(context, const ServisHatasi('En az bir uzmanlık seçin.'));
      return;
    }
    final servis = ServisScope.of(context);
    setState(() => _bekle = true);
    await dene(context, () async {
      if (_kayit) {
        await servis.kayitOl(
          ad: _ad.text,
          telefon: _telefon.text,
          eposta: _eposta.text,
          sifre: _sifre.text,
          rol: _rol,
          uzmanliklar: _uzmanliklar.toList(),
        );
      } else {
        await servis.girisYap(_eposta.text, _sifre.text);
      }
    });
    if (mounted) setState(() => _bekle = false);
  }

  Future<void> _sifremiUnuttum() async {
    if (_eposta.text.trim().isEmpty) {
      mesajGoster(
          context, const ServisHatasi('Önce e-posta adresinizi yazın.'));
      return;
    }
    final ok = await dene(
        context, () => ServisScope.of(context).sifreSifirla(_eposta.text));
    if (ok && mounted) {
      mesajGoster(
          context,
          const ServisHatasi(
              'Şifre yenileme bağlantısı e-postanıza gönderildi.'));
    }
  }

  Future<void> _denemeGiris(Rol rol) async {
    setState(() => _bekle = true);
    final kontrol = UygulamaKontrol.of(context);
    await dene(
        context,
        () => kontrol != null
            ? kontrol.demoGir(rol)
            : ServisScope.of(context).girisYap(
                BellekServis.denemeHesaplari[rol]!,
                BellekServis.denemeSifresi));
    if (mounted) setState(() => _bekle = false);
  }

  @override
  Widget build(BuildContext context) {
    final deneme = ServisScope.of(context).denemeModu;
    const roller = [Rol.musteri, Rol.usta];
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _karsilama(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                            value: false,
                            label: Text('Giriş yap'),
                            icon: Icon(Icons.login)),
                        ButtonSegment(
                            value: true,
                            label: Text('Kayıt ol'),
                            icon: Icon(Icons.person_add)),
                      ],
                      selected: {_kayit},
                      onSelectionChanged: (s) =>
                          setState(() => _kayit = s.first),
                    ),
                    const SizedBox(height: 16),
                    Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_kayit) ...[
                            const Text('Hesap türü',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final r in roller)
                                  ChoiceChip(
                                    label: Text(r.ad),
                                    avatar: Icon(_rolIkonu(r), size: 18),
                                    selected: _rol == r,
                                    onSelected: (_) => setState(() => _rol = r),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _ad,
                              decoration: const InputDecoration(
                                  labelText: 'Ad soyad',
                                  prefixIcon: Icon(Icons.badge)),
                              textCapitalization: TextCapitalization.words,
                              validator: (v) => (v ?? '').trim().length < 3
                                  ? 'Adınızı yazın'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _telefon,
                              decoration: const InputDecoration(
                                  labelText: 'Telefon',
                                  prefixIcon: Icon(Icons.phone)),
                              keyboardType: TextInputType.phone,
                              validator: (v) => (v ?? '')
                                          .replaceAll(RegExp(r'\D'), '')
                                          .length <
                                      10
                                  ? 'Telefon numaranızı yazın'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _eposta,
                            decoration: const InputDecoration(
                                labelText: 'E-posta',
                                prefixIcon: Icon(Icons.email)),
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            validator: (v) => (v ?? '').contains('@')
                                ? null
                                : 'Geçerli bir e-posta yazın',
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _sifre,
                            obscureText: _sifreGizli,
                            decoration: InputDecoration(
                              labelText: 'Şifre',
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(_sifreGizli
                                    ? Icons.visibility
                                    : Icons.visibility_off),
                                onPressed: () =>
                                    setState(() => _sifreGizli = !_sifreGizli),
                              ),
                            ),
                            validator: (v) => (v ?? '').length < 6
                                ? 'En az 6 karakter'
                                : null,
                            onFieldSubmitted: (_) => _gonder(),
                          ),
                          if (_kayit && _rol == Rol.usta) ...[
                            const SizedBox(height: 16),
                            const Text('Uzmanlıklarınız',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                for (final t in arizaTurleri)
                                  FilterChip(
                                    avatar:
                                        Icon(t.ikon, size: 18, color: t.renk),
                                    label: Text(t.ad),
                                    selected: _uzmanliklar.contains(t.id),
                                    onSelected: (s) => setState(() => s
                                        ? _uzmanliklar.add(t.id)
                                        : _uzmanliklar.remove(t.id)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Usta hesapları yönetici onayından sonra iş almaya başlar.',
                              style: TextStyle(fontSize: 13, color: soluk),
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _bekle ? null : _gonder,
                            icon: _bekle
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : Icon(_kayit ? Icons.person_add : Icons.login),
                            label: Text(_kayit ? 'Hesap oluştur' : 'Giriş yap'),
                          ),
                          if (!_kayit && !deneme)
                            TextButton(
                              onPressed: _bekle ? null : _sifremiUnuttum,
                              child: const Text('Şifremi unuttum'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _denemeKutusu(deneme),
                    TextButton(
                      onPressed: _projeHakkinda,
                      child: const Text('Proje hakkında'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Üstteki görsel ve başlık
  Widget _karsilama() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 250,
          child: Image.asset(
            'assets/gorsel/karsilama.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0.6, -1),
            semanticLabel: 'Evin önünde el sallayan usta',
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -26),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('UstaNet',
                    style: TextStyle(
                        fontSize: 30,
                        letterSpacing: -0.8,
                        height: 1.1,
                        color: anaRenk,
                        fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text(
                    'Evde bir şey mi bozuldu? Fiyatı gör, saati seç, usta gelsin.',
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: soluk,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _projeHakkinda() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('UstaNet nedir?',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              SizedBox(height: 8),
              Text(
                'Evdeki arıza için ortalama fiyatı görüp usta çağırdığın bir '
                'uygulama. Ustalar da randevularını, bütçelerini ve notlarını '
                'buradan yürütür.\n\nProje geliştirme aşamasında. Hesap açmadan '
                'denemek için müşteri, usta ya da yönetici girişini '
                'kullanabilirsin.',
                style: TextStyle(fontSize: 15, height: 1.45),
              ),
              SizedBox(height: 14),
              Text('Atilla Kurhan · atillakurhan.com',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }

  // Hesap açmadan denemek için hazır girişler
  Widget _denemeKutusu(bool demodayim) {
    final gercegeDon = UygulamaKontrol.of(context)?.gercegeDon;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: zemin,
        border: Border.all(color: cizgi),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Hesap açmadan dene',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          const Text('Örnek kayıtlar hazır, yaptıkların kaydedilmez.',
              style: TextStyle(fontSize: 13, color: soluk)),
          const SizedBox(height: 8),
          for (final r in Rol.values)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _bekle ? null : () => _denemeGiris(r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: r == Rol.musteri ? ikinciRenk : nane,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_rolIkonu(r), size: 22, color: murekkep),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('${r.ad} olarak gir',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                  const Icon(Icons.chevron_right, color: soluk),
                ]),
              ),
            ),
          if (gercegeDon != null)
            TextButton.icon(
              onPressed: _bekle ? null : gercegeDon,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Demodan çık, gerçek hesapla gir'),
            ),
        ],
      ),
    );
  }

  IconData _rolIkonu(Rol r) => switch (r) {
        Rol.musteri => Icons.person,
        Rol.usta => Icons.engineering,
        Rol.yonetici => Icons.admin_panel_settings,
      };
}
