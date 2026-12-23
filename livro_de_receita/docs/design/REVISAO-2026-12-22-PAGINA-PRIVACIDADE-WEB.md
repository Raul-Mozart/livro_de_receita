# Revisão de design: página web da Política de Privacidade (2026-12-22)

Escopo: `paginas-apps/public/livro-de-receitas/privacidade/index.html`, `public/index.html`, `public/estilo.css`.
Restrições: texto do jurídico intocado (POLITICA-PRIVACIDADE.md); ADR-004 (sem JS, CSP `default-src 'none'; style-src 'self'`,
sem `style=` inline, sem fontes de terceiros).

**Nota: 8,5/10** (9,0 após os ajustes aplicados abaixo). Nenhum CRÍTICO ou ALTO.

## Conferido e aprovado
- `lang="pt-BR"`, `charset`, `viewport` corretos nas duas páginas.
- Hierarquia: 1 `h1` → `h2` (exclusão, depois 1 a 10) → `h3` só dentro da exclusão; sem salto de nível.
- Exclusão em destaque: caixa no topo com link para `#como-excluir-sua-conta`, e a seção é a primeira do documento,
  com nome do app e do desenvolvedor (exigência da Play). `section aria-labelledby` cria região nomeada para leitor de tela.
  `scroll-margin-top` no `:target`. A raiz também liga direto para a âncora.
- Listas semânticas (`ol` para passos, `ul` para itens; aninhada válida dentro de `li`).
- Contraste (WCAG AA), calculado:

| Par | Claro | Escuro |
|---|---|---|
| Texto / fundo | #1f1f1f / #fff = 16,8:1 | #ececec / #141414 = 15,5:1 |
| Link / fundo | #b3261e / #fff = 6,6:1 | #ffb4ab / #141414 = 10,9:1 |
| Link / caixa de destaque | #b3261e / #fdecea = 5,8:1 | #ffb4ab / #3a1f1d = 8,9:1 |
| Texto / caixa de destaque | 14,4:1 | 12,7:1 |
| Contorno de foco (3px, cor do link) | ≥ 5,8:1 (mín. 3:1) | ≥ 8,9:1 |

- Links sublinhados (não dependem só da cor). Foco visível com `:focus-visible`. Links externos com `rel="noopener noreferrer"`.
- Fonte em `rem`, `font-size: 100%` na raiz: respeita a fonte ampliada do navegador. Coluna de 44rem no computador.
- CSP respeitada: nenhum estilo inline, nenhum script.

## Achados e ajustes

| # | Sev. | Onde | Problema | Correção | Estado |
|---|---|---|---|---|---|
| 1 | MÉDIO | estilo.css | Listas com recuo padrão de 40px: a lista aninhada em "O que pode ficar" fica com ~250px úteis em 360px | `ul, ol { padding-left: 1.5rem }` | Aplicado |
| 2 | MÉDIO | estilo.css | E-mail e URL longos sem quebra: com fonte ampliada (200%) em 320–360px geram rolagem lateral (WCAG 1.4.10 Reflow) | `overflow-wrap: break-word` no `body` | Aplicado |
| 3 | BAIXO | privacidade (exclusão; item 7, 2 pontos) | 3 menções do e-mail em texto puro, enquanto as outras são `mailto:` (consistência; tocar abre o app de e-mail no celular) | Envolvidas em `<a href="mailto:...">`, texto igual | Aplicado |
| 4 | BAIXO | as duas páginas | Sem `<meta name="color-scheme">`: clarão branco antes do CSS carregar no tema escuro | Meta adicionada | Aplicado |
| 5 | BAIXO | privacidade | Data sem semântica | `<time datetime="2026-12-22">` (texto igual) | Aplicado |
| 6 | BAIXO | estilo.css | Sem resposta visual ao passar o mouse no link | `a:hover { text-decoration-thickness: 2px }` | Aplicado |
| 7 | BAIXO | privacidade | Página longa (10 seções) sem sumário; no celular, achar "Seus direitos" exige rolagem | Sugerido: `<nav aria-label="Nesta página">` com links para os `id` já existentes. Adiciona rótulo novo, por isso não aplicado | Decisão do dono/jurídico |
| 8 | BAIXO | privacidade (texto) | Data "2026-12-22" em ISO; o padrão do produto para pessoas é dd/mm/aaaa (22/12/2026) | Sugerir ao jurídico na próxima versão do texto | Encaminhado |
| 9 | BAIXO | index.html raiz | Sem `meta description` (resultado de busca) | Opcional | Não aplicado |

## Reconferir
Visual em 360px e 1280px, claro e escuro, após o deploy (sem prints nesta revisão; análise pelo código).
