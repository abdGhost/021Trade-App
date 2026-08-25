import 'package:intl/intl.dart';

final rupeeFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

String compactRupee(num value) => rupeeFormat.format(value);
