# TEXTOS.md · Livro de Receitas (microcopy)

> Dono: designer-ux. Fonte das regras: `docs/negocio/REGRAS.md`. Os textos vivem no código; este arquivo é a
> referência aprovada. Criado em 2026-12-13 na revisão do diff `4b49702..a9ab196` (RN-005, RN-013, RN-016, RN-017, RN-020).

## Tom de voz
- Frases curtas, voz ativa, "você". Sem jargão técnico, sem culpar a pessoa, sem exclamação em erro.
- Erro diz o que aconteceu e como resolver. Mensagem com ponto final (inclusive validação de campo).
- Assistente de voz: frase falada curta, uma ideia por frase; evitar pronome ambíguo ("ele") e parênteses.
- Impessoal na interface ("Não foi possível..."); 1ª pessoa só no assistente ("Quer que eu repita...").

## Cadastro · diálogo "Adicionar/Editar Ingrediente" (RN-013)
| Elemento | Texto |
|---|---|
| Campo | Quantidade |
| Ajuda (helperText, sempre visível) | Deixe em branco para "a gosto". |
| Erro: não é número | Use números, como 0,5 ou 2. Para "1/2", digite 0,5. |
| Erro: negativo | A quantidade não pode ser negativa. |
| Erro: acima do teto (100.000) | A quantidade máxima é 100.000. Confira o número. |
| Erro: nome vazio (ao tocar Adicionar/Salvar) | Digite o nome do ingrediente. |
- Campo nome: `autovalidateMode: onUserInteraction` (como a quantidade), para o erro sumir assim que a pessoa digitar.
- Teclado: `TextInputType.numberWithOptions(decimal: true)`, sem `inputFormatters` que bloqueiem caracteres (alguns
  teclados só mostram "."; a leitura aceita "." e ",").
- Toque em Adicionar/Salvar com campo inválido: valida todos os campos, mostra o erro e põe o foco no primeiro inválido
  (o TalkBack lê rótulo + erro). Nunca ficar sem resposta.

## Linha do ingrediente (cadastro e detalhes · RN-013)
- "sal a gosto" · "2 ovos" · "1,5 xícara de leite". Decimal com vírgula; inteiro sem ",0".

## Diálogo de rascunho (RN-017)
| Elemento | Texto |
|---|---|
| Título | Continuar o rascunho? |
| Corpo (com nome) | Você começou "{nome}" e não salvou. Se descartar, o rascunho será apagado. |
| Corpo (sem nome) | Você começou uma receita e não salvou. Se descartar, o rascunho será apagado. |
| Botões | Descartar · Continuar (ação principal à direita) |
- Não fecha ao tocar fora. Voltar = decidir depois: abre o cadastro vazio e mantém o rascunho.

## Importação de texto · categoria desconhecida (RN-016) · SnackBar 6 s
- Com categoria atual: A categoria "{X}" não existe no app. A receita ficou em {Atual}; troque se quiser.
- Sem categoria: A categoria "{X}" não existe no app. Escolha uma categoria antes de salvar.
  (junto, marcar o campo Categoria com o erro de validação, para a instrução não sumir com a SnackBar)
- Texto sem categoria e nenhuma escolhida: Receita importada. Escolha a categoria antes de salvar. (mesmo erro no campo)

## Importação de texto · quantidade não entendida (MÉDIO 6, 2026-12-20)
- 1 item: 1 ingrediente ficou "a gosto" porque a quantidade não foi entendida. Confira na lista de ingredientes.
- N itens: {N} ingredientes ficaram "a gosto" porque a quantidade não foi entendida. Confira na lista de ingredientes.
- Com aviso de categoria: uma SnackBar só, categoria primeiro, separados por espaço. Duração 10 s quando houver os
  dois avisos (texto de até 3 linhas; 6 s não dá tempo de ler com fonte ampliada), 6 s com um só.
- Aspas duplas em "a gosto", como no `helperText` do campo ("Deixe em branco para "a gosto".").

## Descartar o que digitou (RN-028 · diálogos com campo de texto, só pelo "voltar" com alteração)
| Elemento | Texto |
|---|---|
| Título | Descartar o que digitou? |
| Botões | Continuar editando · Descartar (Descartar à direita) |
- Os dois como `TextButton` sem cor de erro (mesmo padrão do diálogo de rascunho): perde só o texto do diálogo
  aberto, nada salvo. Toque fora e "voltar" nesta pergunta = Continuar editando.
- "Alterações ainda não enviadas" e "Como usar o assistente": toque fora não fecha; "voltar" fecha (RN-028).

## Categoria no cadastro (RN-020)
- Rótulo "Categoria"; dica "Selecione uma categoria"; erro "Escolha a categoria da receita."

## Excluir conta (RN-025 · parecer jurídico 2026-12-13, item A · layout em `TELA-EXCLUIR-CONTA.md`)
| Elemento | Texto |
|---|---|
| Item do menu da conta | Excluir conta |
| AppBar da tela | Excluir conta |
| Título | Excluir sua conta? |
| Abertura da lista | Isto apaga para sempre: |
| Item 1 | todas as suas receitas, na nuvem e neste celular; |
| Item 2 | as fotos das receitas guardadas no app (as fotos da galeria do celular não são apagadas); |
| Item 3 | o rascunho, as unidades salvas e o progresso do preparo; |
| Item 4 | sua conta (e-mail e senha). |
| Aviso 1 | Alterações que ainda não foram enviadas à nuvem também se perdem. |
| Aviso 2 | Se a conta estiver aberta em outro celular, ele sai da conta e apaga as receitas guardadas nele quando se conectar à internet. |
| Destaque | Não é possível desfazer. |
| Cópia (só com e-mail definido) | Quer uma cópia das suas receitas antes? Peça por e-mail: {email} |
| Link (só com URL definida) | O que acontece com os meus dados |
| Campo | Digite sua senha para confirmar |
| Tooltip do olho | Mostrar senha · Esconder senha |
| Botões | Excluir conta (destrutivo, `colorScheme.error`) · Cancelar |
| Carregando | Excluindo sua conta… Não feche o app. |
| Sem internet | Excluir a conta precisa de internet. Conecte-se e tente de novo. |
| Senha errada | Senha incorreta. |
| Muitas tentativas | Muitas tentativas. Aguarde alguns minutos e tente de novo. |
| Falha no meio | Não foi possível concluir a exclusão. Tente de novo. |
| Sucesso (no login) | Sua conta foi excluída. |
| Excluída fora deste aparelho (no login, P24) | Esta conta foi excluída. As receitas guardadas neste celular também foram apagadas. |
- P24: texto próprio, não reaproveitar o de sucesso. Quem vê não excluiu aqui: "Sua conta foi excluída." soa como erro do
  app e não explica por que as receitas sumiram. Não citar "em outro aparelho" (a exclusão pode ter vindo de pedido por
  e-mail ao suporte). Os dois avisos são lidos pelo TalkBack ao abrir o login (anúncio feito por quem define o aviso:
  `ExcluirContaPage` no sucesso, `AuthGate` na exclusão fora do aparelho; a `LoginPage` não anuncia), pois o cartão nasce
  junto com a tela e não é anunciado sozinho.
- Não usar "Tem certeza?" nem exclamação; o botão repete o verbo do título ("Excluir conta"), nunca "OK"/"Sim".

## Sessão vencida ou inválida (T-409 · decisão do dono 2026-12-20 · no login)
| Elemento | Texto |
|---|---|
| Aviso no login | Por segurança, entre de novo na sua conta. Nada foi apagado: suas receitas voltam assim que você entrar. |
- Sem "sessão", "token" ou "expirou" (jargão; "expirou" ainda soa como perda). "Por segurança" explica sem culpar a pessoa
  e cobre as causas (token vencido, senha trocada, acesso revogado). "Nada foi apagado" vem antes da ação para tirar o
  susto de quem vê o app vazio no login; não citar "neste celular" (o texto de P24 usa isso para dizer o contrário).
- Visual: o mesmo cartão do aviso de conta excluída serve sem variação. Ele já é neutro (`surfaceContainerHighest`,
  `Icons.info_outline` em `onSurfaceVariant`, texto `onSurface`), não parece erro (R-12). Não usar ícone de alerta nem
  cor de erro: a situação é informativa e nada se perdeu.
- Mesmo comportamento dos outros avisos: anunciado ao TalkBack pelo `AuthGate` (quem define o aviso) ao ir para o login;
  some quando a pessoa começa a digitar o e-mail. O e-mail da conta recusada vem preenchido no campo (`emailInicial`, só
  em memória; menos digitação, reconhecer em vez de lembrar).

## Política de Privacidade (J-04 · ADR-004 · especificado em 2026-12-20)
URL em constante única (ex.: `lib/util/links.dart`): `kUrlPoliticaPrivacidade` =
`https://<projeto>.pages.dev/livro-de-receitas/privacidade/` e `kAncoraExclusao` = id da seção "Como excluir sua conta"
no HTML publicado = `como-excluir-sua-conta` (id da `POLITICA-PRIVACIDADE.md`; ADR-004 alinhado em 2026-12-20). Um helper só,
`abrirPolitica(context, {String? ancora})`, usado pelos 3 pontos: `launchUrl(uri, mode: LaunchMode.externalApplication)`.
Enquanto a URL não existir, os 3 pontos ficam ocultos (não publicar com placeholder).

| Onde | Componente | Texto visível | Rótulo TalkBack (`Semantics(label:…, link: true)`) |
|---|---|---|---|
| Login e Criar conta (rodapé, os 2 modos) | `TextButton` | Política de Privacidade | Política de Privacidade, abre no navegador |
| Menu da conta (tela inicial) | `PopupMenuItem` valor `'privacidade'`, ícone `Icons.privacy_tip_outlined` + `Icons.open_in_new` (16 dp, decorativo) à direita | Política de Privacidade | Política de Privacidade, abre no navegador |
| Excluir conta (link já previsto) | `TextButton`, abre `kUrlPoliticaPrivacidade#kAncoraExclusao` | O que acontece com os meus dados | O que acontece com os meus dados, abre no navegador |
| Falha ao abrir (`launchUrl` retorna `false` ou lança exceção) | SnackBar 6 s, ação "Copiar link" | Não foi possível abrir o navegador. Copie o link e abra em outro aplicativo. | (lido pelo TalkBack automaticamente) |
| Após "Copiar link" (`Clipboard.setData` com a URL completa, inclusive âncora) | SnackBar 3 s | Link copiado. | idem |

Regras:
- Login/cadastro: rodapé **neutro e informativo**, sem "Ao criar a conta, você concorda…". Motivo: não há Termos de
  Uso, a base legal da conta não é consentimento (Política, item 3) e "concordar" implícito não vale como consentimento
  na LGPD (art. 8º) e soaria como aceite forçado. Mudança para aceite explícito só por parecer do juridico.
- Posição no login: último item da coluna, depois de "Já tenho conta: entrar" / "Não tem conta? Criar conta", com
  `SizedBox(height: 16)` antes; centralizado. Fica habilitado mesmo com `_enviando` (só abre o navegador).
  ```
  [        Entrar / Criar conta        ]
         Esqueci minha senha
       Não tem conta? Criar conta
                (16 dp)
         Política de Privacidade       <- sublinhado, onSurfaceVariant
  ```
- Estilo do rodapé: `foregroundColor: colorScheme.onSurfaceVariant` (≥ 4,5:1 nos temas claro e escuro), 14 sp,
  `TextDecoration.underline` (link não depende só de cor), `minimumSize: Size(48, 48)` (o TextButton M3 tem 40 dp
  de altura por padrão). Não usar o vermelho dos links de ação: é secundário, não deve competir com "Criar conta".
- Menu da conta, ordem: e-mail (desabilitado) · Sair · **Política de Privacidade** · divisor · Excluir conta
  (detalhe em `TELA-EXCLUIR-CONTA.md` seção 1). Item com 48 dp (padrão do `PopupMenuItem`); cor padrão do texto.
- O ícone `open_in_new` sinaliza saída do app; fica fora da semântica (o rótulo já diz "abre no navegador").
- SnackBar: mostrar com o `ScaffoldMessenger` da página (no menu, depois que o popup fecha). Sem internet o navegador
  abre e mostra o próprio erro: o app não tenta detectar.
- Log da falha só com o tipo (`debugPrint`), sem a URL completa nem dado do usuário.

## Progresso do preparo (RN-023 · layout em `TELA-PROGRESSO-PREPARO.md`)
| Elemento | Texto |
|---|---|
| Faixa (visível) | Ingredientes: {x} de {n} · Passos: {y} de {m} |
| Faixa (TalkBack) | Progresso: {x} de {n} ingredientes separados, {y} de {m} passos feitos. |
| Botão | Recomeçar (ícone `restart_alt`) |
| Tooltip | Desmarcar tudo e recomeçar o preparo |
| Dica TalkBack do botão | Desmarca todos os ingredientes e passos |
| SnackBar após Recomeçar (10 s) | Preparo recomeçado. · ação: Desfazer |
| Após Desfazer (4 s) | Marcações restauradas. |
| Ao abrir com progresso (4 s) | Continuando de onde você parou. |
| Ao abrir após edição (6 s) | A receita foi editada. O preparo recomeçou do zero. |
| Último passo marcado (4 s) | Receita concluída. Da próxima vez, ela abre desmarcada. |
- Sem diálogo de confirmação: o Desfazer cobre o toque acidental.

## Assistente (falas em voz alta · RN-002, RN-003, RN-004, RN-005)
| Situação | Fala |
|---|---|
| Passo sem fogo | A receita não informa o fogo para o passo {N}. Ele diz: {texto}. |
| Passo sem tempo | A receita não informa um tempo para o passo {N}. Ele diz: {texto}. |
| Passo sem temperatura (P4) | A receita não informa a temperatura para o passo {N}. Ele diz: {texto}. |
| Receita sem temperatura | A receita não informa a temperatura. |
| Próximo ingrediente (T-283) | O próximo ingrediente é {item}. ({item} = forma falada: "2 ovos", "sal a gosto") |
| Preaquecer sem tempo | A receita não informa um tempo para preaquecer o forno. Ela só pede o forno já quente no passo {N}. |
| Ingrediente anterior (T-378; só lê, não move o indicador) | O ingrediente anterior é {item}. |
| Ingrediente anterior no 1º ingrediente (T-378) | Você está no primeiro ingrediente, não tem ingrediente antes dele. |
| Anterior no passo 1 | Você está no primeiro passo, não tem passo antes dele. Quer que eu repita o passo 1? |
| Próximo no último passo (T-409) | Você está no último passo, não tem passo depois dele. Quer que eu repita o passo {N}? ({N} = número do último passo) |
| Próximo com todos os passos concluídos e o marcador antes do último (fora do preparo; sugestão do designer-ux 2026-12-22) | Todos os passos já foram concluídos, não tem passo depois do último. (sem oferecer repetir) |
| Ingredientes do passo anterior (T-387; cozinhando, "repete o ingrediente do passo anterior"; só lê, não move o passo) | O passo {N} usa {lista}. ({lista} = forma falada, ordem da lista, unida por "e": "3 ovos e 1 xícara de leite") |
| Passo anterior sem ingrediente da lista (T-387) | O passo {N} não usa ingrediente da lista. Ele diz: {texto} |
| Ingredientes do passo anterior, no passo 1 (T-387) | Mesma fala de "Anterior no passo 1". |
- T-387: verbo descritivo ("usa"), não imperativo ("use"), porque a fala é sobre um passo já feito; o "Para isso, use …" fica só no "explica o passo", que orienta o que fazer agora. "Ele diz: {texto}" segue a família "A receita não informa...".
| Ingrediente em temperatura ambiente (T-366; "a manteiga é em temperatura ambiente?") | A receita pede {item}. (sem "Sim", para não parecer aprovar troca, como em "posso usar derretida em vez de temperatura ambiente?"; só quando o texto do ingrediente diz "temperatura ambiente" e o nome bate com a pergunta) |
| Ler passo | O passo {N} é: {texto} |
| Aviso de cozimento (ave, carne moída, porco) | Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro. |
| Dica final, receita sem passos e com ingredientes (L5) | Posso dizer os ingredientes e as quantidades. Esta receita não tem modo de preparo cadastrado. |
| Dica final, receita sem passos e sem ingredientes (L5) | Esta receita ainda não tem ingredientes nem modo de preparo. Edite a receita para eu poder ajudar. |
- Família "A receita não informa..." decidida pelo analista (B2, 2026-12-14, `docs/negocio/DECISOES.md`): mesma redação da RN-003 e do prompt da IA; mudar a redação = mudar a família toda.
- `{texto}` sem ponto final duplicado (se o passo já termina em ".", "!" ou "?", não acrescentar ".").
- Sem IA (RN-027, P29): nenhuma fala promete "o que quiser" ou conhecimento fora da receita; a dica diz o que o assistente faz com o que está cadastrado (L5, 2026-12-14).

### Tempos falados (P28 · 2026-12-14)
- Por extenso, nunca "1:30" na fala: TTS pt-BR tende a ler "1:30" como horário ("uma e trinta").
- Singular e plural: "1 minuto", "1 segundo", "1 hora"; zero omitido ("0:45" = "45 segundos"; "2:00" = "2 minutos").
- Minutos e segundos unidos por "e": "1 minuto e 30 segundos". Horas e minutos idem: "1 hora e 30 minutos".
- Somas ("cerca de..."): abaixo de 10 minutos, manter os segundos ("cerca de 2 minutos e 45 segundos"); a partir de 10 minutos, arredondar ao minuto.
- Texto do passo lido em voz alta passa pela mesma conversão (micro-ondas "1:30" = minutos e segundos; fora dele, horas e minutos); a tela mostra o texto original.
