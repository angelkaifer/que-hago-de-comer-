/// Ajusta la cantidad de una línea de ingrediente a otras raciones.
///
/// Escala el primer número del principio de la línea: entero («400 g»),
/// decimal con coma o punto («1,5 kg»), fracción («1/2 vaso») o fracción
/// unicode («½»). Las líneas sin cantidad («Sal», «Aceite») no cambian.
///
/// Args:
///   linea: texto del ingrediente.
///   factor: raciones deseadas entre raciones de la receta (> 0).
///
/// Returns:
///   La línea con la cantidad escalada, con coma decimal si hace falta.
String escalarIngrediente(String linea, double factor) {
  if (factor == 1) return linea;
  final m = RegExp(r'^(\s*)(\d+\s*/\s*\d+|\d+(?:[.,]\d+)?|[½¼¾⅓⅔])')
      .firstMatch(linea);
  if (m == null) return linea;
  final valor = _leer(m.group(2)!);
  if (valor == null) return linea;
  return '${m.group(1)}${_escribir(valor * factor)}${linea.substring(m.end)}';
}

const _unicode = {'½': 0.5, '¼': 0.25, '¾': 0.75, '⅓': 1 / 3, '⅔': 2 / 3};

double? _leer(String texto) {
  if (_unicode.containsKey(texto)) return _unicode[texto];
  if (texto.contains('/')) {
    final [a, b] = texto.split('/').map((p) => int.parse(p.trim())).toList();
    return b == 0 ? null : a / b;
  }
  return double.parse(texto.replaceAll(',', '.'));
}

String _escribir(double valor) {
  if (valor >= 10) return valor.round().toString();
  final redondeado = (valor * 10).round() / 10;
  if (redondeado == redondeado.roundToDouble()) {
    return redondeado.round().toString();
  }
  return redondeado.toString().replaceAll('.', ',');
}
