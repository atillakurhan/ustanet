import 'package:intl/intl.dart';

String tarihYaz(DateTime t) => DateFormat('d MMM y', 'tr_TR').format(t);

String tarihSaatYaz(DateTime t) =>
    DateFormat('d MMM y HH:mm', 'tr_TR').format(t);

String saatYaz(DateTime t) => DateFormat('HH:mm', 'tr_TR').format(t);

String gunYaz(DateTime t) => DateFormat('EEE d MMM', 'tr_TR').format(t);

String ayYaz(DateTime t) => DateFormat('MMMM y', 'tr_TR').format(t);

String kisaAyYaz(DateTime t) => DateFormat('MMM', 'tr_TR').format(t);

DateTime gunBasi(DateTime t) => DateTime(t.year, t.month, t.day);

// Bugün / Yarın / Dün, değilse "Sal 29 Ara"
String yakinGunYaz(DateTime t, DateTime simdi) {
  final fark = DateTime.utc(t.year, t.month, t.day)
      .difference(DateTime.utc(simdi.year, simdi.month, simdi.day))
      .inDays;
  return switch (fark) {
    0 => 'Bugün',
    1 => 'Yarın',
    -1 => 'Dün',
    _ => gunYaz(t),
  };
}
