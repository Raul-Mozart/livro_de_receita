# Progresso do preparo e "Recomeçar" · Detalhes da receita (RN-023, P12/P22)

> Dono: designer-ux. Criado em 2026-12-13. Tela: `lib/pages/recipe_details_page.dart`. Textos aprovados em `TEXTOS.md`
> (seção "Progresso do preparo"). Sem DESIGN-SYSTEM.md ainda: usar papéis do `Theme.of(context).colorScheme`, nunca cor solta.

## Objetivo
Quem volta à receita no meio do preparo vê o que já fez e consegue zerar tudo com um toque, sem medo de zerar por engano.

## 1. Onde fica e quando aparece
Faixa de progresso **entre a foto e o título "Ingredientes"**, dentro do scroll (rola com o conteúdo):

```
+------------------------------------------------+
| [ foto 250px ]                                 |
+------------------------------------------------+
| Ingredientes: 3 de 8 · Passos: 2 de 6   [↻ Recomeçar] |
|------------------------------------------------|
| Ingredientes                                   |
| [x] ~~2 ovos~~                                 |
```

- Aparece **só quando há ao menos 1 marcação** (ingrediente ou passo). Sem marcação: a faixa não existe (sem espaço vazio).
- Longe do FAB (canto inferior direito) e fora da AppBar (já tem 3 ações; um 4º ícone iria para menu escondido e ficaria
  perto de "Excluir receita", ação destrutiva).
- Junto: dar `padding` inferior de 88dp ao conteúdo do scroll, para o FAB não cobrir o último passo e seu checkbox.

## 2. Componente
- Container: `Padding` horizontal 16dp, vertical 8dp; `Row` com texto (`Expanded`) + botão. Fundo
  `colorScheme.surfaceContainerHighest` (ou `surfaceVariant`), cantos 12dp. Texto `bodyMedium`, cor `onSurfaceVariant`.
- Fonte ampliada (200%): se não couber, o `Row` vira `Wrap`/`Column` (botão abaixo, alinhado à esquerda). Nunca cortar texto.
- Botão: `TextButton.icon`, ícone `Icons.restart_alt`, rótulo **Recomeçar**, cor `colorScheme.primary` (não usar cor de erro:
  a ação se desfaz). Alvo mínimo 48x48dp (padrão do `TextButton`; não reduzir com `visualDensity`/`tapTargetSize`).
- Tooltip (toque longo): "Desmarcar tudo e recomeçar o preparo".
- TalkBack: o texto da faixa com `Semantics(label: ...)` por extenso (ver TEXTOS); o botão lê "Recomeçar, botão" e a
  dica (`Semantics(hint:)`) "Desmarca todos os ingredientes e passos". Ordem de foco: faixa → botão → "Ingredientes".
- Contagem: ingredientes = marcados/total; passos = marcados/total. Receita sem ingredientes ou sem passos: omitir o
  trecho vazio ("Passos: 2 de 6").

## 3. Confirmação: "Desfazer" por SnackBar (sem diálogo)
Recomendação: **zera na hora e oferece Desfazer**. Diálogo pede 2 toques precisos com a mão suja toda vez; o toque acidental
é raro e o Desfazer o cobre com 1 toque (Nielsen: controle e liberdade; prevenção sem fricção).
- Ao tocar: desmarca tudo, apaga o progresso guardado (RN-023 item 2), a faixa some, mostra SnackBar "Preparo recomeçado." com ação **Desfazer**,
  duração **10 s** (mão ocupada demora). Com TalkBack ativo o Flutter já mantém a SnackBar até a pessoa agir.
- Desfazer: restaura as marcações, o passo atual e o modo exatamente como estavam (guardar a cópia em memória antes de
  zerar) e grava de novo no aparelho. Mostra "Marcações restauradas." (4 s, sem ação).
- Sair da tela com a SnackBar aberta = Recomeçar confirmado (cópia em memória descartada).
- Se o assistente de voz estiver ativo, ao recomeçar o passo atual volta ao 1º; o assistente não fala nada por conta disso.

## 4. Mensagens ao abrir a receita
| Situação | Mostra | Texto / duração |
|---|---|---|
| Progresso restaurado | SnackBar, sem ação | "Continuando de onde você parou." · 4 s |
| Progresso descartado porque a receita foi editada (P22) | SnackBar, sem ação | "A receita foi editada. O preparo recomeçou do zero." · 6 s |
| Sem progresso guardado | nada | — |
| Receita concluída na vez anterior | nada (abre desmarcada) | — |

- Uma SnackBar por abertura; só depois de a receita carregar (não durante o carregamento).
- Ao marcar o **último passo** (receita concluída, RN-023 item 1): SnackBar "Receita concluída. Da próxima vez, ela abre
  desmarcada." · 4 s. As marcações continuam na tela até sair; se a pessoa desmarcar algo antes de sair, volta a guardar.

## Estados
- Carregando: faixa não aparece (só depois de restaurar). Erro ao ler o progresso: abrir do zero, sem mensagem
  (log só com o tipo do erro). Erro ao gravar: silencioso na tela; marcação continua funcionando.
- Sem internet: nada muda (progresso é local).
