# TELA-EXCLUIR-CONTA · Livro de Receitas (app)

> Dono: designer-ux. Criado em 2026-12-13. Regra: `docs/negocio/REGRAS.md` RN-025 (ordem e mensagens) e RN-008
> (muitas tentativas). Texto jurídico: `docs/juridico/PARECERES.md` 2026-12-13, item A. Falas: `TEXTOS.md`
> seção "Excluir conta". Escopo: só o app; a página web (ADR-001) fica para depois.

## 1. Entrada: menu da conta (tela inicial)
`lib/widgets/appbar_customizado.dart`, `PopupMenuButton` do ícone `account_circle` (tooltip "Conta").
Ordem dos itens:
1. e-mail conectado (desabilitado, como hoje);
2. **Sair** (`Icons.logout`);
3. **Política de Privacidade** (`Icons.privacy_tip_outlined`, valor `'privacidade'`; J-04, 2026-12-20; textos e
   falha ao abrir em `TEXTOS.md` seção "Política de Privacidade");
4. `PopupMenuDivider()`;
5. **Excluir conta** (`Icons.delete_forever`, valor `'excluir'`), ícone e texto em `colorScheme.error`.

Por quê: fica ao lado de "Sair" (exigência da Play: fácil de achar), mas por último e separado por divisor, para
não ser tocado por engano no lugar de "Sair" (Fitts/prevenção de erro). O menu não apaga nada: só abre a tela.
Novo callback `aoExcluirConta` no `AppbarCustomizado`, ao lado de `aoSair` (mesma condição: só com `auth`).

## 2. Formato: tela cheia (não diálogo)
`Navigator.push` de uma página `ExcluirContaPage`. Motivo: corpo longo (lista + avisos) + campo de senha + teclado;
num `AlertDialog` isso rola dentro do diálogo e quebra com fonte ampliada (200%). Tela cheia tem voltar padrão do
Android e cabe o texto sem cortar.

```
+------------------------------------------+
| <-  Excluir conta                        |  AppBar (voltar = Cancelar)
+------------------------------------------+
| [!] Excluir sua conta?                   |  headlineSmall, Semantics(header)
|                                          |
| Isto apaga para sempre:                  |  bodyLarge
|  • todas as suas receitas, na nuvem e    |
|    neste celular;                        |
|  • as fotos das receitas guardadas no    |
|    app (as fotos da galeria do celular   |
|    não são apagadas);                    |
|  • o rascunho, as unidades salvas e o    |
|    progresso do preparo;                 |
|  • sua conta (e-mail e senha).           |
|                                          |
| Alterações que ainda não foram enviadas  |  bodyMedium, onSurfaceVariant
| à nuvem também se perdem.                |
| Se a conta estiver aberta em outro       |
| celular, ele sai da conta e apaga as     |
| receitas guardadas nele quando se        |
| conectar à internet.                     |
|                                          |
| +--------------------------------------+ |  Container errorContainer / onErrorContainer
| | Não é possível desfazer.             | |  titleMedium bold
| +--------------------------------------+ |
| Quer uma cópia das suas receitas antes?  |  só se houver e-mail de contato (ver 6)
| Peça por e-mail: mozartlabs.suporte      |
| O que acontece com os meus dados  ->     |  TextButton, só se houver URL da Política
|                                          |
| [ Digite sua senha para confirmar  (o) ] |  TextFormField
|   Senha incorreta.                       |  errorText (quando houver)
|                                          |
| [        Excluir conta (vermelho)      ] |  FilledButton, largura total
| [              Cancelar                ] |  TextButton/OutlinedButton, largura total
+------------------------------------------+
```
- Corpo num `SingleChildScrollView` com padding 16 dp (24 dp entre blocos); `SafeArea`; rola acima do teclado.
- Botões empilhados no fim do conteúdo (não fixos no rodapé: assim a pessoa passa pelo texto antes de chegar a eles).
  "Excluir conta" acima, "Cancelar" abaixo, 8 dp entre eles, altura mínima 48 dp.
- Sem ação principal "convidativa": não há foco automático no botão de excluir.

## 3. Componentes e tokens
| Elemento | Especificação |
|---|---|
| Campo de senha | `obscureText`, `autofillHints: [AutofillHints.password]`, `keyboardType: visiblePassword` só quando visível, `textInputAction: done` (done = não dispara a exclusão; só valida). Rótulo "Digite sua senha para confirmar". Sufixo `IconButton` mostrar/ocultar com tooltip "Mostrar senha" / "Esconder senha" (igual a `login_page.dart`). |
| Botão Excluir conta | `FilledButton`, `backgroundColor: colorScheme.error`, `foregroundColor: colorScheme.onError`. Habilitado só com senha não vazia (campo vazio → botão desabilitado; evita toque sem resposta). |
| Botão Cancelar | `OutlinedButton` (ou `TextButton`) em cor padrão. `Navigator.pop`, nada é apagado. |
| Aviso "Não é possível desfazer." | `errorContainer`/`onErrorContainer`, ícone `warning_amber` decorativo (`excludeSemantics`). |
| Cores | Só tokens do `ColorScheme` (nada de `Colors.red.shade600`). M3 claro: error #B3261E sobre branco ≈ 6,5:1; onError branco sobre #B3261E ≈ 6,5:1; onErrorContainer sobre errorContainer > 7:1. Escuro: usa os pares do `ColorScheme` escuro (mesmos contrastes). |

## 4. Estados
| Estado | Gatilho | O que a tela faz | Texto |
|---|---|---|---|
| Inicial | abriu a tela | campo vazio, "Excluir conta" desabilitado | — |
| Sem internet | toque em Excluir sem conexão (checar antes de chamar o servidor, e também tratar `network-request-failed`) | nada é apagado; erro em `SnackBar` + permanece na tela com a senha digitada | Excluir a conta precisa de internet. Conecte-se e tente de novo. |
| Senha errada | reautenticação falha (`wrong-password`/`invalid-credential`) | `errorText` no campo, campo limpo, foco de volta no campo; nada é apagado | Senha incorreta. |
| Muitas tentativas | `too-many-requests` (RN-008) | `errorText` no campo; botão segue habilitado (o servidor decide) | Muitas tentativas. Aguarde alguns minutos e tente de novo. |
| Carregando | depois da senha confirmada e durante todo o processo | `PopScope(canPop: false)`; AppBar sem seta de voltar; campo, Cancelar e Excluir desabilitados; no lugar do texto do botão: `CircularProgressIndicator` 20 dp + "Excluindo sua conta…"; `Semantics(liveRegion)` anuncia | Excluindo sua conta… Não feche o app. |
| Falha no meio | qualquer erro depois da senha confirmada (queda de rede, servidor) | volta ao estado editável, senha mantida, banner de erro acima dos botões (`errorContainer`, liveRegion) | Não foi possível concluir a exclusão. Tente de novo. |
| Sucesso | conta apagada e dados locais limpos | `signOut`, pilha limpa até o login; login mostra aviso | Sua conta foi excluída. |

Detalhes:
- Ordem do processo é a da RN-025, passo 4 (senha no servidor → receitas na nuvem com confirmação → conta →
  aparelho → login). A tela só mostra "Carregando"; o progresso por etapa não aparece (a pessoa não precisa dele).
- Carregando: o toque fora não existe (tela cheia) e o voltar do sistema/gesto é ignorado; não mostrar diálogo
  "quer cancelar?" (cancelar no meio é exatamente a falha que se quer evitar).
- Falha no meio: o mesmo botão "Excluir conta" retoma (RN-025, 5). Não sugerir "sair e entrar" nem outro caminho.
- Sucesso no login: mensagem em cartão fixo acima do formulário (não `SnackBar`, que some e pode não ser lida),
  com `Semantics(liveRegion: true)`; some quando a pessoa começa a digitar ou toca em entrar/criar conta.
  O login recebe isso por parâmetro (ex.: `LoginPage(aviso: ...)`) ou estado no `AuthGate`.

## 5. Acessibilidade
- Ordem de foco = ordem visual: voltar → título → corpo → aviso → (cópia/link) → campo → Excluir conta → Cancelar.
- Título com `Semantics(header: true)`; lista com marcadores lida item a item (cada item um `Text`, marcador
  decorativo excluído da semântica).
- Ícone de mostrar/ocultar com tooltip (vira o rótulo do TalkBack). Ícone do aviso: decorativo.
- Botão desabilitado: TalkBack lê "Excluir conta, desativado"; o rótulo do campo já explica o que falta.
- Erros (senha, muitas tentativas, falha, sem internet) e o "Excluindo…" anunciados (`errorText` do campo é lido;
  banner e indicador com `liveRegion`). Senha errada: foco volta ao campo.
- Alvos ≥ 48×48 dp (botões em largura total com `minimumSize: Size.fromHeight(48)`; IconButton padrão 48 dp;
  TextButton do link com padding que garanta 48 dp de altura).
- Fonte ampliada 200%: tudo rola; nenhum texto com altura fixa; botões crescem em altura.
- Contraste: ver tabela da seção 3; texto secundário em `onSurfaceVariant` (≥ 4,5:1 nos esquemas M3).
- Não depender só de cor: o botão diz "Excluir conta" e o aviso diz "Não é possível desfazer." em texto.

## 6. Pendências (não bloqueiam a tela)
- E-mail de contato: `mozartlabs.suporte@gmail.com` (dono, 2026-12-20; constante `kEmailContato` em `lib/util/links.dart`). A frase
  "Quer uma cópia…" aparece desde então.
- Link "O que acontece com os meus dados" → seção "Como excluir sua conta e seus dados" da Política (âncora
  `kAncoraExclusao`; traz "O que é apagado" e "O que pode ficar"), atualizado em 2026-12-20 (antes: seção 6). Mostrar só
  quando a URL existir; abre no navegador pelo helper `abrirPolitica` (`url_launcher`, ADR-004). Posição: depois do
  aviso "Não é possível desfazer.", antes do campo de senha. Falha ao abrir: SnackBar de `TEXTOS.md`.
- Revisão do designer-ux após implementar (passo 6 do fluxo).
