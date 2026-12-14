# Revisão de interface · Cadastro e tema (T-321, T-285, T-172) · 14/12/2026

Revisão feita pelo código, sem aparelho. Base `42eb047` + alterações não commitadas em `lib/pages/cadastro_page.dart` e `lib/main.dart`.
Nota geral: **8/10**. Nada BLOQUEANTE, CRÍTICO ou ALTO. As correções de contraste do T-321 e a cor do botão do T-285 estão aprovadas.

## Contraste medido (WCAG 2.2, fórmula de luminância relativa)
| Elemento | Cor | Fundo | Contraste | Mínimo | OK |
|---|---|---|---|---|---|
| Contorno normal (campos do diálogo e tema) | #616161 | #FFFFFF / #FAFAFA | 6,2:1 / 5,9:1 | 3:1 | sim |
| Contorno com foco | red.shade600 #E53935 | #FFFFFF | 4,2:1 | 3:1 | sim |
| Contorno e texto de erro (padrão M3) | #B3261E | #FFFFFF | 6,5:1 | 4,5:1 | sim |
| "Sair mesmo assim" (`colorScheme.error`) | #B3261E | #ECE6F0 (diálogo M3 padrão) | 5,3:1 | 4,5:1 | sim |
| Contorno antigo (red.shade300) | #E57373 | #FFFFFF | 2,99:1 | 3:1 | não (removido dos campos) |

Hipótese a confirmar: o `ThemeData` usa Material 3 com `primarySwatch: Colors.red` e sem `colorScheme`. No M3, o `primarySwatch`
não gera o `colorScheme`, que fica no padrão M3 (primário roxo #6750A4, erro #B3261E). Os valores de erro e de fundo acima partem disso.
Os `backgroundColor: Colors.white` nos diálogos do cadastro apontam na mesma direção. Ver R-05.

## Achados
| ID | Sev. | Onde | Problema | Princípio | Correção |
|---|---|---|---|---|---|
| R-01 | MÉDIO | `cadastro_page.dart:1063` | `key: ValueKey(_categoriaId)`: quando a pessoa escolhe a categoria, a key muda e o campo é recriado. O `FocusNode` e o nó de semântica antigos são descartados, então o foco do menu não tem para onde voltar. O TalkBack perde o foco e costuma ir para o topo ou para lugar nenhum. O estado do `FormField` também é zerado. | WCAG 2.4.3 (ordem de foco), Nielsen (controle do usuário) | Só recriar o campo quando a categoria mudar por código: criar `int _categoriaCampoVersao = 0;`, usar `key: ValueKey(_categoriaCampoVersao)` e incrementar o contador junto de cada `_categoriaId =` feito por código (linhas 131, 248, 288 e 831), nunca no `onChanged`. Teste: escolher a categoria e conferir que o `Element` do `DropdownButtonFormField<int>` é o mesmo antes e depois (`tester.element(...)` idêntico) e que `FocusManager.instance.primaryFocus` não é nulo. |
| R-02 | MÉDIO | `cadastro_page.dart:1085` e `:1087` | O erro diz "Selecione uma categoria", mas o TEXTOS.md manda "Escolha a categoria da receita.". O texto também repete a dica (`hintText`), então o TalkBack lê a mesma frase duas vezes. | Consistência (TEXTOS.md), linguagem clara | Trocar as duas strings por `'Escolha a categoria da receita.'`. |
| R-03 | BAIXO | `main.dart:99-107`, com reflexo em Categoria e Nome (`cadastro_page.dart:1078`, `:1099`) e no login (`login_page.dart:114`) | O `enabledBorder` e o `focusedBorder` do tema não têm raio (4dp, o padrão). Os campos definem só `border` com raio 8. Resultado: o canto fica com 4dp nos estados normal e de foco e muda para 8dp no erro. | Consistência visual | No `inputDecorationTheme`, usar `borderRadius: BorderRadius.circular(8)` em `border`, `enabledBorder` e `focusedBorder`. Trocar a cor do `border` (linha 100) de `Colors.red.shade300` para `Color(0xFF616161)`: no M3 essa cor não é pintada (o erro e o desabilitado usam as cores padrão), mas ela engana quem lê o código. |
| R-04 | BAIXO | Os 9 campos de diálogo (ex.: `cadastro_page.dart:475-482`, `:658-665`, `:875-882`, `:1359-1369`, `:1587-1597`) | Repetem à mão o que o tema já faz: #616161 escrito de duas formas (`Color(0xFF616161)` e `Colors.grey.shade700`, mesmo valor), foco com 1dp contra 2dp no tema e raio 4. O `labelStyle` fixo em cinza impede o rótulo de mudar de cor no foco e no erro. | Design system (tokens, nada solto) | Depois de R-03, apagar `labelStyle`, `enabledBorder` e `focusedBorder` dos 9 `InputDecoration` e deixar só `labelText` e `helperText`. Para o rótulo não ficar roxo no foco (ver R-05), pôr no tema `floatingLabelStyle: WidgetStateTextStyle.resolveWith((s) => TextStyle(color: s.contains(WidgetState.error) ? const Color(0xFFB3261E) : s.contains(WidgetState.focused) ? const Color(0xFFD32F2F) : const Color(0xFF616161)))` e `labelStyle: const TextStyle(color: Color(0xFF616161))`. Usar red.shade700 #D32F2F (5,0:1) e não red.shade600 (4,2:1), porque o rótulo é texto pequeno. |
| R-05 | BAIXO | `main.dart:75-114` | Sem `colorScheme`, o app herda o roxo do M3 onde não há cor fixa: cursor e alças de seleção dos campos, `TextButton` sem estilo (o "Cancelar" do diálogo de sair) e o fundo lilás #ECE6F0 dos `AlertDialog` sem `backgroundColor`. | Consistência de marca e do design system | Item separado no backlog (mexe no app inteiro): definir `colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE53935)).copyWith(primary: const Color(0xFFD32F2F), error: const Color(0xFFB3261E))` e depois retirar os `Colors.red.shade600` e `Colors.white` fixos. Antes, confirmar a hipótese com `debugPrint('${Theme.of(context).colorScheme.primary}')`. |
| R-06 | BAIXO | `cadastro_page.dart:826-849` | Quando o texto importado não traz categoria nenhuma, o campo ganha o erro, mas não há SnackBar nem anúncio: no TalkBack a importação acontece em silêncio. Também não há confirmação de sucesso da importação. | Visibilidade do estado (Nielsen 1), WCAG 4.1.3 (mensagens de status) | Se `avisoCategoria == null && _categoriaId == null`, mostrar a SnackBar "Receita importada. Escolha a categoria antes de salvar." (6 s, texto já registrado no TEXTOS.md). |

## Respostas aos pontos pedidos
1. **Contornos (T-321): aprovado.** Os campos e o tema passam de 3:1 em todos os estados (tabela acima). Os `Border.all(color: Colors.red.shade300)`
   que sobraram (`cadastro_page.dart:1122`, `:1217`, `:1274`, `:1507`) contornam seções e a área da foto. São decorativos: as seções
   têm título e as ações ficam em botões próprios. O critério 1.4.11 não se aplica a eles e **não precisam mudar**. Se o R-05 for
   feito, podem virar um token de contorno decorativo (ex.: `outlineVariant`) para tirar a cor solta.
2. **Autofocus.** "Adicionar Passo": bom. **"Adicionar Ingrediente": recomendo** `autofocus: true` no campo Nome (`cadastro_page.dart:1352`):
   digitar é a única tarefa do diálogo, e isso poupa um toque, como no passo. **"Editar Passo" e "Editar Ingrediente": não recomendo.**
   O texto já existe, a pessoa costuma corrigir um ponto específico e vai tocar onde quer o cursor. Com o teclado aberto direto,
   ele cobre metade de um passo longo. Observação: o `unfocus` do `_abrirDialogo` roda ao abrir (linha 1024), e não ao fechar. Mesmo
   assim, isso evita que o teclado reabra no campo de trás depois do pop, e o teste confirma.
3. **Erro na categoria após importar (T-285 M5): aprovado.** Segue o TEXTOS.md (o erro fica na tela depois que a SnackBar some). Falta
   trocar o texto (R-02) e avisar quando o texto não traz categoria (R-06).
4. **"Sair mesmo assim" com `colorScheme.error` (T-285): aprovado.** O contraste é de 6,5:1 no branco e 5,3:1 no fundo M3 do diálogo, coerente
   com "Excluir conta" (`appbar_customizado.dart:103`). A ordem dos botões está correta (Cancelar à esquerda, ação à direita).
5. **Foco com TalkBack (T-172): há risco.** Ver R-01 (correção com contador de versão).

## O que está bom
- Contraste de todos os contornos de campo resolvido, sem depender só da cor: o erro também vem em texto.
- Erro da categoria persistente após importar, como pede a especificação.
- Diálogos que não fecham ao tocar fora, foco no primeiro campo inválido (A2) e campos descartados só no fim da animação.
- Cor de ação destrutiva vinda do tema, e não fixa.
