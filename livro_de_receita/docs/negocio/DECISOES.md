# Decisões de produto — Livro de Receitas
Decisão técnica (stack, nuvem) = ADR em `../../../../.harness/memory/architecture-decisions/` e no `CLAUDE.md` do
projeto. Aqui ficam as decisões de produto (fonte entre parênteses). Perguntas abertas no fim.

| Data | Decisão | Motivo | Alternativas descartadas |
|---|---|---|---|
| 2026-12-07 | Assistente dá a referência geral da culinária, como sugestão, quando a receita não informa tempo, temperatura ou ponto; sem IA, só diz que a receita não informa (RN-003, RN-006) | Pedido do dono: "a receita não informa" não ajuda quem está cozinhando | Manter só "a receita não informa"; tabela fixa de tempos no app (cobertura pequena, manutenção); IA responder sem marcar que é sugestão (confunde com a receita) |
| 2026-12-07 | Pergunta só de informação nunca marca nem desmarca ingrediente ou passo (RN-005) | Passo era desmarcado quando a IA devolvia marcações junto de uma resposta informativa | Confiar na IA para não devolver marcações |

## Perguntas abertas (para o dono)
Bloqueantes primeiro. Recomendação do analista entre colchetes.

1. **RN-004 Segurança alimentar** (bloqueante para publicar). Adotar as salvaguardas para carnes, aves, ovos e peixes
   e a recusa para conservas, fermentação, sobras, alergias, bebês e gestantes? Opções: (a) adotar como está;
   (b) adotar só a parte de "como conferir o ponto"; (c) não adotar. [Recomendo (a).]
2. **RN-005 extensão.** Pergunta de informação também não muda o passo atual nem o modo? Opções: (a) sim, nunca muda;
   (b) muda só se a pessoa pedir para ir ao passo. [Recomendo (a): quem pergunta "quanto tempo leva o macarrão?" no
   passo 4 não espera voltar ao passo 2.]
3. **RN-003 escopo.** A referência geral vale só para o que está na receita aberta? Opções: (a) só ingrediente,
   técnica ou etapa da receita; (b) qualquer dúvida de culinária. [Recomendo (a), coerente com a RN-001.]
4. **RN-003 passo sem tempo.** Perguntou o tempo de um passo que não informa, mas outro passo informa: (a) responder
   pela RN-003 (não informa + referência); (b) citar o tempo do outro passo, como hoje. [Recomendo (a).]
5. **RN-001 e RN-002** (confirmação). Confirmar como regras do produto o que já está no código. [Recomendo confirmar.]
6. **Descoberta do app.** Consolidar aqui as regras de cadastro, categorias, limites e nuvem (hoje só no código)?
   [Recomendo sim, antes da publicação.]
