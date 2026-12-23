# Revisão de segurança · T-389, T-390 e página da Política (ADR-004)

- Data: 2026-12-23 · Revisor: revisor-seguranca (gravado pelo Claude principal; o papel do revisor não grava arquivos)
- Base: `4574793` + diff não commitado (`arquivos_da_conta.dart`, `exclusao_conta.dart`, `auth_gate.dart`, `main.dart`,
  `cadastro_page.dart`); `paginas-apps` (`438e27c` + ajustes do designer `4292d58`).
- Sem acesso ao Firebase real, sem deploy.

**Veredito: APTO.** Nenhum CRÍTICO, ALTO ou MÉDIO. 3 BAIXO (todos corrigidos) e 4 INFORMATIVO.

## Pontos conferidos (T-389)
- Path traversal pelo uid: protegido (`uidValido` `^[A-Za-z0-9_-]{1,128}$`; erro tratado, log só com o tipo).
- Path traversal pelo campo `imagem`: protegido (`p.canonicalize` + `p.isWithin` pasta a pasta; link simbólico apaga
  o link, pasta do app é privada).
- Apagar algo de B: `contas/<uid B>/` nunca é permitida; arquivos antigos da raiz não são tocados (o fluxo chama
  `apagarPastaDaConta`, não `apagarDaConta`). Resta a pasta comum `receitas_images/` (SEC-T389-01).
- Ler `users/A/receitas` do cache logado como B: correto (cache local, nada vai à rede; escritas pendentes separadas por
  usuário; nada aparece para B).
- Gatilho: só `user-not-found` real do servidor no `reload` de A, na janela de troca de conta; não provocável de fora.
- Logs: mensagens fixas + `runtimeType`; sem uid, e-mail ou caminho.

## Achados
| ID | Sev. | Descrição | Estado |
|---|---|---|---|
| SEC-T389-01 | BAIXO | Fotos de `receitas_images/` citadas por A apagadas sem conferir se B também as cita (A poderia gravar por fora um `imagem` apontando para foto de B no mesmo aparelho) | **Corrigido**: `limparPastaDeContaExcluida` tira da lista as fotos citadas pela conta conectada (cache, `canonicalize`); teste `SEC-T389-01` |
| SEC-T389-02 | BAIXO | Conta marcada como excluída só depois de esperar a fila e apagar fotos: progresso de A pedido no meio podia recriar a pasta | **Corrigido**: `ArquivosDaConta.marcarExcluida` no início de `limparPastaDeContaExcluida`, `LimpezaDeContaExcluida.limpar` e `ExclusaoDeConta._apagarDadosLocais`; teste `SEC-T389-02` |
| SEC-T389-03 | INFO | `apagarFotosDaConta` montava a pasta permitida sem validar o uid (uid vazio = `contas/` inteira) | **Corrigido**: retorna sem apagar com uid inválido (`ArquivosDaConta.uidValido`); teste `SEC-T389-03` |
| SEC-T390-01 | INFO | Juntar partes ao nome não fura limite (não há limite de nome de ingrediente nem de texto de passo); texto colado enorme pode passar de 1 MiB por documento e a receita deixa de sincronizar sem aviso (já existia) | Backlog: limite de nome de ingrediente e de texto de passo em `problemaNaReceita` + `firestore.rules` |
| SEC-ADR004-01 | BAIXO | Rotina de exclusão/cópia por e-mail vulnerável a "Reply-To" forjado; SPF/DKIM só "na dúvida"; cópia sem rotina | **Corrigido** em `docs/arquitetura/OPERACAO.md`: SPF/DKIM = PASS sempre, confirmação por mensagem nova ao e-mail do Authentication, cópia só para o e-mail da conta, rotina da cópia escrita |
| SEC-ADR004-02 | INFO | `_headers` adequado (CSP `default-src 'none'`, XFO DENY, no-referrer, nosniff, Permissions-Policy). HSTS dispensável em `pages.dev` (TLD `.dev` no preload); com domínio próprio, acrescentar `Strict-Transport-Security: max-age=31536000; includeSubDomains`. Opcional: `Cross-Origin-Opener-Policy: same-origin` | Registrado |
| SEC-ADR004-03 | INFO | Links externos https com `rel="noopener noreferrer"`, sem `target=_blank`/script/img/iframe/form; `mailto` com assunto codificado; sem segredos; README correto | OK |

## Riscos aceitos (coerentes com a Política, "O que pode ficar")
- R1: com a T-389, a cópia das receitas de A no cache do Firestore fica no aparelho (sem `clearPersistence`, por regra),
  inacessível para B, até limpar os dados ou desinstalar.
- R2: fotos antigas de A que não estejam no cache ficam no aparelho (limpeza best-effort).
