# Avaliação T-200 — Conteúdo gerado por IA no assistente de voz

RASCUNHO · 2026-12-14 (atualizado à tarde: opção (d) adotada) · base legal e políticas consultadas em 2026-12-13 e 2026-12-14 (fontes no fim)

Não sou advogado; esta avaliação orienta a conformidade e não substitui um profissional.
Pedido: encaminhamento do analista-negocio de 2026-12-07 (T-200). Escopo: Google Play (IA generativa), termos da API
Gemini, LGPD, CDC/responsabilidade pela orientação culinária e avisos na interface. Itens gerais (exclusão de conta,
Política publicada, contato) seguem no `CHECKLIST.md` (J-01 a J-18) e não são repetidos aqui.

## Opção adotada (DONO, 2026-12-14, T-333): (d) lançar sem IA
O lançamento sai **só com o interpretador local** (RN-027; `docs/negocio/DECISOES.md`). A IA (Gemini via backend)
vira recurso de um **plano pago futuro**, com descoberta própria (PP-01..PP-11). Efeito:
- **Não se aplicam ao lançamento:** IA-01 a IA-07, IA-10, IA-11, IA-13 (parte de IA) e os textos T1-T6. Ficam
  guardados abaixo como requisitos do plano pago. IA-06 (idade) volta como PP-06; IA-07 (plano do Gemini) volta na
  descoberta do plano.
- **Continuam valendo no lançamento:** IA-08 e IA-09 na parte local (recusa de saúde, alergia, bebês, gestantes e
  validade; aviso P15; "a receita não informa" sem inventar dado), IA-12 (sem decisão automatizada) e IA-14 (ECA
  Digital, agora CHECKLIST J-25, sem o 18+ do Gemini).
- **Condição:** build de lançamento sem `--dart-define=ASSISTANT_AI_ENABLED=true` (CHECKLIST J-24; trava em
  `lib/assistant/recipe_assistant_service.dart` l. 80-109 e 218-219, conferida em 2026-12-14).
- Política de lançamento sem IA: `POLITICA-PRIVACIDADE.md`; trechos de IA guardados em
  `POLITICA-PRIVACIDADE-PLANO-PAGO-IA.md` (não vigente). Ficha e questionários da Play: CHECKLIST J-23 (não citar IA;
  responder que o app não gera conteúdo com IA generativa).
- Novo para o plano pago (além do que está abaixo): assinatura pela Google Play Billing com preço, renovação,
  cancelamento e teste grátis claros antes da contratação (CDC arts. 6º, III, 31 e 49; Decreto 7.962/2013), Termos de
  Uso obrigatórios, e PP-10 (quem recebe: pessoa física, MEI ou empresa; contador).

O restante deste documento é a análise de 2026-12-14 (manhã), válida **para o plano pago**: revalidar os termos do
Gemini e a política de IA da Play antes de ligá-lo.

## Como o assistente usa a IA (pelo código, 2026-12-14; vale para o plano pago)
- O interpretador local responde primeiro; só o que ele não entende vai ao backend (RN-006), que chama o Gemini
  (`backend/src/providers.js`, modelo padrão `gemini-flash-lite-latest`, reservas 3.1/3.5 flash-lite em `config.js`).
- Vai ao Gemini: fala transcrita (até 500 caracteres), últimas 12 falas, receita aberta (título, categoria, até 60
  ingredientes e passos), marcações e passo atual (`DADOS-PESSOAIS.md` D9). Não vão e-mail, nome nem UID.
- Saída limitada: JSON com esquema fixo (`prompt.js`), escopo só da receita (RN-001), recusa de saúde, alergia,
  bebês, gestantes e validade antes da IA (`foodSafety.js`, `topicRefusal`), pós-filtro determinístico de segurança
  alimentar (`applyFoodSafety`, RN-004).
- A resposta é **falada** (TTS); o app sabe se veio da IA (`source: 'backend'` em `recipe_assistant_service.dart`).
- Não existem hoje: aviso de IA, botão de relato, Termos de Uso, confirmação de idade (grep em `lib/` sem resultado).
- `providers.js` não define `safetySettings`: nos modelos Gemini 2.5 ou mais novos, o padrão dos filtros é **Off** [5].
- Backend sem hospedagem de produção (roda no PC do dono; `docs/arquitetura/ARQUITETURA.md`).

## Achados
Legenda: ✅ ok · ⚠️ atenção · ❌ risco. "Bloqueia" = bloqueia a publicação na Play **com a IA ligada**.

| ID | Item | Situação | Fundamento | Ação | Bloqueia |
|---|---|---|---|---|---|
| IA-01 | O app está no escopo da política de IA da Play? | ⚠️ INCERTO | Política cobre "chatbot em que a interação com a IA é recurso central"; fora do escopo: "apps de produtividade que usam IA para melhorar um recurso existente" [1][2]. O assistente é recurso do app, e a IA é reserva do interpretador local | Tratar como **dentro do escopo** (custo baixo, evita reprovação). A revisão de IA da Play pode demorar mais [3] | — |
| IA-02 | Relato de conteúdo ofensivo **dentro do app** | ❌ não existe | Play: apps de IA generativa "devem ter recurso de relato ou sinalização no app", que permita relatar conteúdo ofensivo **sem sair do app**, e usar os relatos para moderar [1] | Item "Relatar resposta" no menu do assistente, com envio feito pelo próprio app (abrir o app de e-mail **sai** do app: não atende). Destino: endpoint do backend ou coleção no Firestore (arquiteto). Dados mínimos em `DADOS-PESSOAIS.md` D13 | **sim** |
| IA-03 | Filtros de segurança do Gemini | ⚠️ | Termos Gemini: o desenvolvedor define as configurações de segurança adequadas e responde pelo uso do conteúdo gerado [4]; padrão Off nos modelos 2.5+ [5]; Play: o desenvolvedor deve evitar que o app gere conteúdo ofensivo [2]; blog da Play (ago/2026): não confiar só no filtro do modelo, testar prompts adversariais e documentar [3] | Definir `safetySettings` explícitos (assédio, discurso de ódio, sexual explícito, conteúdo perigoso) e testar falso positivo em receita legítima (faca, flambar, álcool). Bateria adversarial documentada em `docs/testes/` | não (fazer antes de lançar) |
| IA-04 | Acesso do revisor da Play à IA | ⚠️ | Blog da Play (ago/2026): contas de teste com acesso completo aos recursos de IA, sem paywall nem bloqueio geográfico [3] | Backend com HTTPS hospedado em produção e conta de teste informada em "Acesso ao app" na Play Console. Backend só no PC do dono = IA não funciona para ninguém | sim, se lançar com IA |
| IA-05 | Aviso de que a resposta é de IA e pode errar | ❌ não existe | A política de IA da Play não exige rótulo [1]; mas CDC art. 6º, III, art. 8º e art. 9º (informar riscos à saúde de forma ostensiva) [6]; LGPD art. 9º (informar compartilhamento) [7] | Aviso na 1ª ativação do assistente (texto T1), acessível depois no menu do assistente | **sim** (custo baixo, tema de saúde) |
| IA-06 | Termos Gemini: idade mínima 18 | ❌ decisão pendente | Termos (vigência 23/03/2026): é preciso ter 18+ e é proibido usar em app "direcionado ou com probabilidade de ser acessado" por menores de 18 [4]. App de receitas com cadastro livre: acesso por adolescentes é provável | Dono escolhe uma opção (abaixo). Nenhuma é segura sem leitura do Google; a (d) é a única sem risco contratual | **sim** |
| IA-07 | Plano gratuito do Gemini | ⚠️ | Gratuito: o Google usa entradas e saídas para melhorar produtos, com revisão humana, e pede para **não enviar dado pessoal**. Pago: não usa para melhorar produtos; guarda por tempo limitado só contra abuso [4]. Expansão para EEE, Suíça ou Reino Unido: **só plano pago** [4] | Recomendo **plano pago** antes de lançar (a fala livre pode conter nomes e dados; no gratuito isso conflita com os termos). Se ficar no gratuito: trecho [SE gratuito] da Política e frase "não fale dados pessoais" no aviso | não, se divulgado (pago recomendado) |
| IA-08 | Uso para aconselhamento médico | ✅ | Termos Gemini: proibido usar para aconselhamento médico [4] | RN-004 recusa saúde, alergia, bebês e gestantes antes da IA (`topicRefusal`). Manter | não |
| IA-09 | Orientação culinária e segurança alimentar | ✅ regras / ⚠️ responsabilidade residual | CDC art. 14 (responsabilidade do fornecedor de serviço, inclusive por informação insuficiente) e art. 51, I (cláusula que exonera é nula) [6]. Se o CDC se aplica a app gratuito sem monetização: INCERTO (sem remuneração direta; advogado se houver reclamação). A responsabilidade civil comum existe de qualquer forma | Cuidado razoável já desenhado: RN-003 (sugestão marcada como "em geral"), RN-004 com pós-filtro, recusa de temas de saúde. Falta só o aviso (IA-05) e o relato (IA-02). Não prometer "seguro" em loja ou campanha (CDC art. 37) | não |
| IA-10 | Transparência na Política (LGPD art. 9º) | ⚠️ | LGPD art. 9º, I, II, V e VII; art. 6º, VI [7] | Rascunho já cobre o envio ao Gemini. Acrescentar: respostas geradas por IA, relato (D13) e idade, se (a)/(c) (trechos T3) | sim (vai na Política, J-04) |
| IA-11 | Base legal do envio à IA | ✅ | Art. 7º, V (serviço pedido pela pessoa ao falar com o assistente) [7] | No plano gratuito, o uso próprio do Google sai da finalidade do app: mais um motivo para o pago (IA-07) | não |
| IA-12 | Decisão automatizada (art. 20) | ✅ não se aplica | Art. 20: decisões que afetem interesses do titular [7] | A IA responde dúvidas; não decide sobre a pessoa | não |
| IA-13 | Termos de Uso | ⚠️ não existem | CDC art. 6º, III; art. 54, §4º (destaque de cláusula que limita direito) [6] | Termos curtos com a seção de IA (T4) e idade, se (a)/(c). Linkar no cadastro junto da Política | não (recomendado; vira sim se escolher (a) ou (c)) |
| IA-14 | ECA Digital (Lei 15.211/2025) | ⚠️ INCERTO | Em vigor desde 17/03/2026; regulamentado pelo Decreto 12.880/2026; ANPD fiscaliza; autodeclaração não basta para conteúdo impróprio [8] | Receita não é conteúdo impróprio, mas app "de acesso provável" por adolescentes pode ter deveres próprios. Analisar na revisão completa antes de publicar; advogado se a opção de idade depender disso | não analisado a fundo |

### IA-06: opções de idade (decisão do dono)
- **(a) App todo 18+.** Público-alvo 18+ na Play Console, Termos de Uso, confirmação "Tenho 18 anos ou mais" no
  cadastro. Simples; corta o público adolescente. Se a autodeclaração basta para o Google: INCERTO (só há resposta
  de fórum, não oficial [9]).
- **(b) Outro provedor ou contrato sem a cláusula de 18 anos.** Gemini via Vertex AI (Google Cloud) ou outro: os
  termos atuais precisam ser lidos; termos antigos do Google Cloud tinham a mesma restrição [9]. Arquiteto confere.
- **(c) App livre, IA só para quem confirmou 18+.** Sem a confirmação, o assistente funciona só com o interpretador
  local (RN-006 já prevê esse modo). Preserva o público, mas o Google pode entender que o "API Client" é o app
  inteiro: INCERTO; confirmar com o Google ou advogado antes de apostar nisso.
- **(d) Lançar sem IA** (backend desligado; só o interpretador local). Tira IA-02, IA-04, IA-06, IA-07 e a parte de
  IA da Política. A IA entra numa versão seguinte, já resolvida.
Minha recomendação: (d) se o lançamento for próximo; (a) se a IA for essencial no lançamento.

## Textos sugeridos (finalizar com o designer-ux)

**T1. Aviso na 1ª ativação do assistente** (antes de cozinhar, não no meio do preparo; acessível depois em "Sobre
as respostas" no menu do assistente)
> **Sobre as respostas do assistente**
> O assistente segue a sua receita. Quando ela não traz uma informação, ele pode dar uma referência geral criada por
> inteligência artificial (Google Gemini). Ela pode conter erros: trate como **sugestão**, confira o ponto do
> alimento e a embalagem. Carnes, aves, peixes e ovos devem ficar bem cozidos por inteiro.
> Sobre alergias, alimentação de bebês e gestantes e validade de alimentos, ele não orienta: consulte um profissional
> ou uma fonte confiável.
> Para responder, o que você fala e a receita aberta são enviados ao nosso servidor e ao serviço de IA do Google.
> Não fale dados pessoais. Achou uma resposta errada ou ofensiva? Use "Relatar resposta" no menu do assistente.
> [Política de Privacidade] · **[Entendi]**

Por voz, não repetir o aviso a cada resposta: o "em geral..." da RN-003 já marca a sugestão.

**T2. Relatar resposta** (menu do assistente; só habilitado se houve resposta da IA na sessão)
> **Relatar a última resposta**
> "[texto da última resposta do assistente]"
> O que houve? ( ) Errada ( ) Perigosa ( ) Ofensiva ( ) Outro
> Comentário (opcional): [campo, até 300 caracteres]
> Vamos receber a sua pergunta e esta resposta, sem seu e-mail e sem a receita inteira.
> **[Enviar]** · [Cancelar]
> Depois: "Obrigado! Vamos analisar." Sem internet: "Sem conexão. Tente de novo quando estiver online." (não perder
> o relato em silêncio).

**T3. Política de Privacidade** (acréscimos ao item 2, "Assistente de voz")
> As respostas que vêm da inteligência artificial são criadas automaticamente e podem conter erros. Elas não usam
> seus dados para tomar decisões sobre você.
> **Relatos de respostas.** Se você usar "Relatar resposta", recebemos a sua pergunta, a resposta do assistente, o
> motivo escolhido, o comentário (se escrever) e a data. Usamos só para corrigir e melhorar o assistente (legítimo
> interesse, art. 7º, IX) e apagamos em até 90 dias depois de analisar.
> [SE opção (a) ou (c):] O assistente com IA é só para maiores de 18 anos, por exigência do serviço de IA do Google.

**T4. Termos de Uso, seção "Assistente com inteligência artificial"**
> As referências gerais do assistente são sugestões geradas por inteligência artificial e podem conter erros.
> Confira o cozimento dos alimentos e siga a sua receita e as embalagens. O assistente não dá orientação de saúde,
> alergias, alimentação de bebês e gestantes ou validade de alimentos. [SE (a)/(c): O uso do assistente com IA é
> permitido só a maiores de 18 anos.] Você pode relatar respostas erradas ou ofensivas pelo próprio app.
(Não incluir cláusula que isente o desenvolvedor de responsabilidade: nula pelo CDC, art. 51, I.)

**T5. Confirmação de idade** [só se (a) ou (c)]
> (a) no cadastro: [ ] "Tenho 18 anos ou mais e li os [Termos de Uso] e a [Política de Privacidade]."
> (c) na 1ª ativação da IA: "O assistente com IA é para maiores de 18 anos. Você tem 18 anos ou mais?"
> [Sim, tenho 18 ou mais] · [Não] → "Tudo bem! O assistente continua te ajudando com a receita, sem as referências
> da IA."

**T6. Ficha da Play (descrição, opcional e recomendado)**
> "Assistente de voz que acompanha a sua receita. Algumas respostas são geradas por IA (Google Gemini) e podem
> conter erros." (Não usar "seguro", "garantido" ou "nutricionista" na ficha.)

## O que fazer agora
1. ~~Dono: escolher a opção de idade e o plano do Gemini~~ Feito: opção (d) em 2026-12-14. Plano do Gemini e idade
   ficam para a descoberta do plano pago (PP-06).
2. Analista: as regras do aviso de IA (T1), do relato (T2, D13) e da idade (T5) entram na descoberta do plano pago,
   não no lançamento.

## O que fazer antes de ligar o plano pago (com a IA ligada)
1. Relato no app (IA-02) e aviso na 1ª ativação (IA-05).
2. `safetySettings` explícitos e bateria adversarial documentada (IA-03).
3. Backend hospedado com HTTPS e conta de teste na Play Console (IA-04).
4. Política com os trechos T3 e Termos de Uso com T4 (IA-10, IA-13).
5. Formulário de Segurança dos dados: declarar texto enviado à IA e relatos (J-15).

## O que monitorar
- Termos da API Gemini (idade, uso de dados por plano) e a política de IA da Play (escopo, relato, rotulagem).
- Orientações definitivas da ANPD sobre aferição de idade (ECA Digital).
- Relatos recebidos: usar para ajustar prompt, filtros e RN-004 (a Play pede isso [1]).

## Fontes
1. Google Play, Conteúdo gerado por IA (consultado em 2026-12-14): https://support.google.com/googleplay/android-developer/answer/13985936
2. Google Play, entendendo a política de IA, escopo (consultado em 2026-12-14): https://support.google.com/googleplay/android-developer/answer/14094294
3. Android Developers Blog, 25/08/2026, segurança em apps de IA generativa (consultado em 2026-12-14): https://android-developers.googleblog.com/2026/08/ensuring-safety-genai-preventing-non-consensual-intimate-content.html
4. Termos adicionais da API Gemini, vigência 23/03/2026 (consultado em 2026-12-14): https://aistudio.google.com/docs/terms
5. Gemini API, configurações de segurança (padrão Off nos modelos 2.5+; consultado em 2026-12-14): https://aistudio.google.com/docs/safety-settings
6. CDC, Lei 8.078/1990 (consultado em 2026-12-13): https://www.planalto.gov.br/ccivil_03/leis/l8078compilado.htm
7. LGPD, Lei 13.709/2018 (consultado em 2026-12-13): https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm
8. ECA Digital: vigência em 17/03/2026 (Agência Senado): https://www12.senado.leg.br/noticias/materias/2026/03/17/eca-digital-para-protecao-on-line-de-criancas-e-adolescentes-entra-em-vigor · ANPD: https://www.gov.br/anpd/pt-br/assuntos/eca-digital/eca-digital-english (consultados em 2026-12-14; texto da lei e do Decreto 12.880/2026 no Planalto: INCERTO, conferir na revisão completa)
9. Fórum oficial de desenvolvedores do Gemini (não oficial como norma): https://discuss.ai.google.dev/t/age-restrictions-in-gemini-api-terms-general-audience-app-rated-3-with-an-adult-only-ai-feature/179916
