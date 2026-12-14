# Revisão de segurança · T-200 (IA-03) + T-285 + T-322 parcial

Data: 2026-12-14 · Base: `42eb047` + diff do lote · Revisor: revisor-seguranca · **Veredito: APTO** (0 CRÍTICO/ALTO/MÉDIO).

## Escopo
1. `backend/src/providers.js`: `safetySettings` do Gemini (assédio, ódio, sexual em BLOCK_MEDIUM_AND_ABOVE; perigoso em
   BLOCK_ONLY_HIGH). Bloqueio (`promptFeedback.blockReason` ou `finishReason` SAFETY/PROHIBITED_CONTENT/BLOCKLIST/SPII/
   RECITATION) lança erro não retentável: sem gasto de cota com reservas, cliente recebe 502 genérico.
   Nomes de categoria e limiar válidos na v1beta; CIVIC_INTEGRITY descontinuada e fora do tema.
   Filtro não defende contra injeção de instrução: a defesa é o system prompt, a resposta em JSON validada e a saída
   da IA tratada como não confiável.
2. `backend/src/foodSafety.js` e `local_recipe_interpreter.dart`: exceções de `lombo`/`pernil` (cordeiro etc.).
   Regex linear (200 KB em ≤ 1 ms), sem ReDoS; porco segue com aviso; paridade app/backend.
3. `arquivos_da_conta.dart` `pastaDeFotos` + `cadastro_page.dart`: uid validado por regex antes do `p.join`;
   `p.basename` + timestamp não sai da pasta; conta excluída → pasta comum.
4. `firebase/test/firestore.rules.test.mjs`: só testes (lote atômico, 450 receitas em 2 lotes, outra conta não lista).

## Achados
| ID | Sev. | Achado | Status |
|---|---|---|---|
| SEC-T285-01 | BAIXO | S-05 em `exclusao_conta.dart` usava a pasta inteira do app: `imagem` adulterada na nuvem apontando para `contas/<outro>/` apagaria arquivos de outra conta do aparelho (CWE-22/639) | CORRIGIDO: só `receitas_images/` e `contas/<uid desta conta>/`; teste em `exclusao_conta_rn025_test.dart` |
| SEC-T285-02 | BAIXO | Exceção de `lombo`/`pernil` sem fim de palavra ("lombo de boizinho" ficava sem aviso) (CWE-185) | CORRIGIDO: `s?\b` no lookahead (backend e app); testes nos dois lados |
| SEC-T285-03 | INFO | `finishReason` OTHER/LANGUAGE/MAX_TOKENS seguem retentáveis (tentam reserva, gastam cota) | Aceito: o reserva pode responder |
| SEC-T285-04 | INFO | App usava `moid[oa]`, backend `moid[oa]s?` | CORRIGIDO junto com o 02 |

## Riscos aceitos (dono decide)
- "Perigoso" em BLOCK_ONLY_HIGH deixa passar conteúdo perigoso de nível médio (troca para não barrar faca/fogo/flambar).
- Limiar MEDIUM pode dar falso positivo em receita: o efeito é cair no interpretador local.
