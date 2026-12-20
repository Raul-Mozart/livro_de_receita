// Quantidade do ingrediente: leitura do que a pessoa digita e texto da tela
// (RN-013, decisões P7, P8 e P23 de 2026-12-13).

/// Teto da quantidade: acima disso é erro de digitação (S-02).
const double quantidadeMaxima = 100000;

/// Número escrito → valor, sem checar limites (T-369, RN-013 "Ponto de milhar"):
/// vírgula é sempre decimal; ponto é milhar quando a parte antes dele tem 1 a 3
/// dígitos sem começar por 0 e cada grupo depois tem exatamente 3 dígitos
/// ("1.000" = 1000, "1.000,5" = 1000,5); qualquer outro ponto é decimal ("1.5",
/// "0.500", "1.0000"). Outras combinações ("1,000.5", "1.5,2") são inválidas.
double? _valorEscrito(String t) {
  final negativo = t.startsWith('-');
  final s = negativo ? t.substring(1) : t;
  String? canonico;
  if (RegExp(r'^\d+(,\d+)?$').hasMatch(s)) {
    canonico = s.replaceAll(',', '.');
  } else if (RegExp(r'^[1-9]\d{0,2}(\.\d{3})+(,\d+)?$').hasMatch(s)) {
    canonico = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d+\.\d+$').hasMatch(s)) {
    canonico = s;
  }
  if (canonico == null) return null;
  final valor = double.tryParse(canonico);
  if (valor == null || !valor.isFinite) return null;
  // SEC-LB-03: "-0" vira 0 (sem "-0" na tela)
  return negativo && valor != 0 ? -valor : valor;
}

/// Lê a quantidade digitada. Aceita vírgula ou ponto; vazio = 0 ("a gosto").
/// Texto que não é número ou número negativo devolve null (nunca vira 0).
double? lerQuantidade(String texto) {
  final t = texto.trim();
  if (t.isEmpty) return 0;
  final valor = _valorEscrito(t);
  if (valor == null || valor < 0 || valor > quantidadeMaxima) return null;
  return valor;
}

/// Mensagem de erro do campo quantidade; null quando o texto é válido.
String? erroQuantidade(String texto) {
  if (lerQuantidade(texto) != null) return null;
  if (RegExp(r'^\s*-\s*\d').hasMatch(texto)) return 'A quantidade não pode ser negativa.';
  final valor = _valorEscrito(texto.trim());
  if (valor != null && valor > quantidadeMaxima) return 'A quantidade máxima é 100.000. Confira o número.';
  return 'Use números, como 0,5 ou 2. Para "1/2", digite 0,5.';
}

/// Número com vírgula decimal e sem ".0": 2 → "2", 1.5 → "1,5".
String formatarQuantidade(double quantidade) {
  if (!quantidade.isFinite) return '';
  if (quantidade == quantidade.roundToDouble()) return quantidade.toInt().toString();
  var texto = quantidade.toStringAsFixed(3);
  texto = texto.replaceFirst(RegExp(r'0+$'), '');
  return texto.replaceAll('.', ',');
}

/// Texto do campo ao editar: 0 fica vazio ("a gosto").
String quantidadeParaCampo(double quantidade) => quantidade <= 0 ? '' : formatarQuantidade(quantidade);

/// Linha do ingrediente na tela: "sal a gosto", "2 ovos", "1,5 xícara de leite".
String textoDoIngrediente({required String nome, required double quantidade, required String unidade}) {
  final n = nome.trim();
  final u = unidade.trim();
  if (quantidade <= 0) return '$n a gosto';
  final q = formatarQuantidade(quantidade);
  return u.isEmpty ? '$q $n' : '$q $u de $n';
}
