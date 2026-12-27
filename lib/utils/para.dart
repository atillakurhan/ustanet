import 'package:intl/intl.dart';

final NumberFormat _tlBicimi = NumberFormat.currency(
  locale: 'tr_TR',
  symbol: '₺',
  decimalDigits: 2,
);

final NumberFormat _tamLira = NumberFormat.currency(
  locale: 'tr_TR',
  symbol: '₺',
  decimalDigits: 0,
);

// Kuruş yoksa virgülden sonrası yazılmaz: ₺2.500 / ₺2.500,50
String paraYaz(int kurus) => kurus % 100 == 0
    ? _tamLira.format(kurus ~/ 100)
    : _tlBicimi.format(kurus / 100);

String paraGirdiMetni(int kurus) {
  if (kurus == 0) return '';
  final lira = kurus ~/ 100;
  final k = kurus % 100;
  return k == 0 ? '$lira' : '$lira,${k.toString().padLeft(2, '0')}';
}

final RegExp _binlikNoktali = RegExp(r'^\d{1,3}(\.\d{3})+$');
final RegExp _sayi = RegExp(r'^\d+(\.\d{1,2})?$');

int? paraOku(String metin) {
  var s = metin.replaceAll('₺', '').replaceAll('TL', '').replaceAll(' ', '');
  s = s.trim();
  if (s.isEmpty) return 0;
  if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (_binlikNoktali.hasMatch(s)) {
    s = s.replaceAll('.', '');
  }
  if (!_sayi.hasMatch(s)) return null;
  final parcalar = s.split('.');
  final lira = int.tryParse(parcalar[0]);
  if (lira == null) return null;
  var kurus = 0;
  if (parcalar.length == 2) {
    kurus = int.parse(parcalar[1].padRight(2, '0'));
  }
  return lira * 100 + kurus;
}
