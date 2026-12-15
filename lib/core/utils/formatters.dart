import 'package:intl/intl.dart';

final _rupiah =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

String formatRupiah(int value) => _rupiah.format(value); // Rp 15.000

String formatTanggal(DateTime d) =>
    DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(d);

String formatTanggalSaja(DateTime d) =>
    DateFormat('dd MMM yyyy', 'id_ID').format(d);

String formatHariTanggal(DateTime d) =>
    DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(d);

String formatTanggalPendek(DateTime d) =>
    DateFormat('EEE, dd MMM', 'id_ID').format(d);

String formatBulanTahun(DateTime d) =>
    DateFormat('MMMM yyyy', 'id_ID').format(d);

String namaBulanPendek(int month) =>
    DateFormat.MMM('id_ID').format(DateTime(2000, month));