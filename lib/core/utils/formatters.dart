import 'package:intl/intl.dart';

final _rupiah =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

String formatRupiah(int value) => _rupiah.format(value); // Rp 15.000

String formatTanggal(DateTime d) =>
    DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(d);

String formatTanggalSaja(DateTime d) =>
    DateFormat('dd MMM yyyy', 'id_ID').format(d);