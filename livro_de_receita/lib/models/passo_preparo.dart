// Modelo de dados para representar um passo de preparo de receita.
// O progresso do preparo fica no aparelho (RN-023), não no passo: o antigo
// campo "feito" deixou de existir; documentos antigos com ele são lidos normalmente.
class PassoPreparo {
  int ordem;
  String descricao;

  // Construtor
  PassoPreparo({
    required this.ordem,
    required this.descricao,
  });

  // Converte o objeto PassoPreparo para um Map (usado para salvar no banco)
  Map<String, dynamic> toMap() => {
        'ordem': ordem,
        'descricao': descricao,
      };

  // Cria um objeto PassoPreparo a partir de um Map (usado para ler do banco)
  factory PassoPreparo.fromMap(Map<String, dynamic> m) => PassoPreparo(
        ordem: (m['ordem'] as num?)?.toInt() ?? 0,
        descricao: (m['descricao'] as String?) ?? '',
      );
}
