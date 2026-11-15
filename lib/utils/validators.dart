import 'formatters.dart';

String? required(String? value, [String field = 'Este campo']) {
  if (value == null || value.trim().isEmpty) {
    return '$field é obrigatório';
  }
  return null;
}

String? email(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Informe seu e-mail';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
    return 'E-mail inválido';
  }
  return null;
}

String? password(String? value, {int min = 6}) {
  final v = value ?? '';
  if (v.isEmpty) return 'Informe a senha';
  if (v.length < min) return 'A senha deve ter pelo menos $min caracteres';
  return null;
}

String? phone(String? value) {
  final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return 'Informe o telefone';
  if (digits.length < 10 || digits.length > 11) {
    return 'Telefone inválido (use DDD + número)';
  }
  return null;
}

String? price(String? value) {
  if (value == null || value.trim().isEmpty) return 'Informe o preço';
  final parsed = parsePrice(value);
  if (parsed == null) return 'Preço inválido';
  if (parsed <= 0) return 'O preço deve ser maior que zero';
  return null;
}

String? minLength(String? value, int min, [String field = 'Este campo']) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return '$field é obrigatório';
  if (v.length < min) return '$field deve ter pelo menos $min caracteres';
  return null;
}
