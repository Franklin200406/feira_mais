import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final NumberFormat _brl = NumberFormat.currency(
  locale: 'pt_BR',
  symbol: 'R\$',
  decimalDigits: 2,
);

/// 89.9 -> 'R$ 89,90'
String formatPrice(double value) {
  // O NumberFormat usa espaço não separável; normaliza para espaço comum.
  return _brl.format(value).replaceAll(' ', ' ');
}

/// 'R$ 89,90' / '89,90' / '1.299,90' / '89.90' -> double; null se inválido.
double? parsePrice(String input) {
  var s = input.replaceAll('R\$', '').replaceAll(RegExp(r'\s'), '');
  if (s.isEmpty) return null;
  if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(s)) {
    s = s.replaceAll('.', '');
  }
  return double.tryParse(s);
}

/// Só dígitos, vírgula e ponto (o teclado numérico não filtra na web).
final List<TextInputFormatter> priceInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
  LengthLimitingTextInputFormatter(12),
];
