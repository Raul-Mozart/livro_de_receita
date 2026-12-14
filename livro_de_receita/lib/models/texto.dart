// Utilidades de texto do cadastro (sem dependência do assistente de voz).

const _comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const _semAcento = 'aaaaaeeeeiiiiooooouuuucn';

/// Minúsculas e sem acento, mantendo o mesmo comprimento do texto
/// (cada letra vira uma letra), para comparar e ordenar.
String chaveDeTexto(String texto) {
  final buffer = StringBuffer();
  // Caractere a caractere: minúscula que muda de tamanho ("İ") fica como está,
  // para os índices da chave valerem no texto original (S-03)
  for (final original in texto.split('')) {
    final lower = original.toLowerCase();
    final c = lower.length == original.length ? lower : original;
    final i = _comAcento.indexOf(c);
    buffer.write(i >= 0 ? _semAcento[i] : c);
  }
  return buffer.toString();
}

// Unidades compostas reconhecidas na importação (RN-016, P19): lista fechada
const _unidadesCompostas = [
  'colheres de sobremesa',
  'colher de sobremesa',
  'colheres de sopa',
  'colher de sopa',
  'colheres de cha',
  'colher de cha',
  'colheres de cafe',
  'colher de cafe',
  'xicaras de cha',
  'xicara de cha',
  'xicaras de cafe',
  'xicara de cafe',
];

/// Separa "xícaras de farinha de trigo" em unidade e nome (RN-016, P9 iii e P19):
/// unidade composta da lista, se houver " de " seguido do nome depois dela; senão, o
/// primeiro " de ". Sem " de ", tudo é nome.
({String unidade, String nome}) separarUnidadeENome(String resto) {
  final texto = resto.trim();
  final chave = chaveDeTexto(texto);
  for (final composta in _unidadesCompostas) {
    final prefixo = '$composta de ';
    if (chave.startsWith(prefixo) && texto.substring(prefixo.length).trim().isNotEmpty) {
      return (unidade: texto.substring(0, composta.length), nome: texto.substring(prefixo.length).trim());
    }
  }
  final idx = chave.indexOf(' de ');
  if (idx == -1) return (unidade: '', nome: texto);
  return (unidade: texto.substring(0, idx).trim(), nome: texto.substring(idx + 4).trim());
}
