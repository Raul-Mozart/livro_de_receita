# Checklist jurídico — Livro de Receitas

Atualizado em 2026-12-22 (Política final, decisão do dono): texto da Política pronto para publicar, sem marcas
[SEM P24]/[COM P24], com os textos (a), (b) e (c) do parecer T-391 ajustados ao T-389 e ao T-409; desenvolvedor
"Mozart Labs" e contato definidos (J-05 deixa de bloquear); J-26 ✅ no texto, mas exige o T-389 no AAB; J-12: a
Política deixa de afirmar cláusulas da ANPD no Firebase (base: art. 33, IX). Parecer em `PARECERES.md` (2026-12-22).
Antes, em 2026-12-20 (T-388): backup do Android desligado; J-29 passa a ✅ e sai dos bloqueios; frase recomendada
para a Política registrada como pendência do dono (parecer T-388). Antes, no mesmo dia (T-391): P24 implementada (J-26 deixa de ser ❌); novos J-28 (cópia local residual de conta
excluída) e J-29 (backup do Android), ambos ⚠️ e sem ❌ novo; a Política só pode ser publicada com os textos do parecer
T-391. Antes, no mesmo dia: **link web de exclusão = seção "Como excluir sua conta" da Política** (T-307, decisão do
dono; sem página web que exclui). Antes: 2026-12-14 (tarde), versão de lançamento sem IA na nuvem (RN-027, opção (d)
da IA-06). Escopo: exclusão de conta, exportação, Política de Privacidade, assistente de voz, IA (T-200).
Base legal e políticas consultadas em 2026-12-13, 2026-12-14 e 2026-12-20 ([1], [5], [14]). Não sou advogado.
Itens não analisados: no fim.
Detalhe da IA (plano pago futuro), opções de idade e textos: `AVALIACAO-T200-IA.md` (IA-01 a IA-14).
Legenda: ✅ ok · ⚠️ atenção · ❌ risco · ➖ não se aplica no lançamento (opção d). "Bloqueia" = bloqueia a publicação
na Google Play.

**Veredito desta rodada (2026-12-22): Política APTA PARA PUBLICAR; app NÃO APTO para a Play** (falta publicar e
ligar as peças, não há problema de texto). Sem bloqueio ligado à IA, desde que o build de lançamento não ligue
`ASSISTANT_AI_ENABLED` (J-24). Bloqueiam a Play: J-02 (publicar a Política e pôr o link com âncora na Play Console:
dono), J-04 (publicar + preencher `kUrlPoliticaPrivacidade` em `lib/util/links.dart`, hoje vazio, o que esconde os
links do app: código; URL na Play Console: dono), J-15 (formulário de Segurança dos dados: dono, com conferência do
revisor-seguranca), J-26 (o AAB precisa ter o T-389: código), J-01 e J-03 (conferências da revisão completa) e a
revisão completa pré-Play (passo 8, inclui J-25). Resolvidos para a Play: J-05 (Mozart Labs + e-mail) e J-29.

| ID | Item | Situação | Fundamento | Evidência | Ação | Bloqueia |
|---|---|---|---|---|---|---|
| J-01 | Exclusão de conta **pelo app** | ⚠️ implementada, conferir | Google Play, exclusão de conta [1]; LGPD art. 18, VI [3] | `lib/pages/excluir_conta_page.dart`, `lib/data/exclusao_conta.dart`, item "Excluir conta" em `lib/widgets/appbar_customizado.dart` (2026-12-14) | Conferir na revisão completa: caminho visível, apaga conta **e** dados (desativar não vale [2]), ordem receitas → conta → aparelho (RN-025) | sim, até conferir |
| J-02 | Exclusão **por link na web** | ❌ texto final pronto (2026-12-22, "Mozart Labs"), não publicado | Play [1] (2026-12-20): link funcional; nome do app ou do desenvolvedor como na ficha; caminho de pedido em destaque; pedido sem voltar ao app; e-mail de atendimento é caminho aceito; se for seção de uma política, "destacada e razoavelmente proeminente"; dados apagados/mantidos e retenção informados; prazo "razoavelmente rápido" | Política, seção "Como excluir sua conta" (início, âncora `#como-excluir-sua-conta`, 2026-12-20). Página web que exclui: descartada (RN-025, T-307; ADR-001 opção A não vale mais) | E-mail criado e nome preenchido (2026-12-22). Falta (dono): conferir que a ficha da Play usa exatamente "Mozart Labs"; publicar a Política (ADR-004); pôr `[URL]#como-excluir-sua-conta` no campo de exclusão da Play Console e no formulário de Segurança dos dados; abrir o link fora do app, em aba anônima, e conferir que cai na seção | sim |
| J-03 | Retenção depois da exclusão informada | ⚠️ texto pronto | Play [1][2]; LGPD art. 16 [3]; Firebase [14] (Auth: apagado de sistemas ativos e backups em até 180 dias; IP do login "algumas semanas") | `DADOS-PESSOAIS.md` D1-D7, D12; Política, seção de exclusão e item 6 | Feito na seção de exclusão. Conferir no console que o projeto não tem backup agendado nem recuperação pontual (PITR) do Firestore; se tiver, declarar o prazo (arquiteto-solucoes) | sim (vai na Política) |
| J-04 | Política de Privacidade publicada (URL na Play Console **e** link/texto dentro do app) | ❌ texto final pronto, não publicada | Play, Dados do usuário [2]; LGPD art. 9º [3] | `POLITICA-PRIVACIDADE.md` (2026-12-22); links no login (`login_page.dart` l. 299-317), no menu (`appbar_customizado.dart` l. 77-109) e na tela de exclusão (`excluir_conta_page.dart` l. 196-205), mas só aparecem com URL: `kUrlPoliticaPrivacidade = ''` em `lib/util/links.dart` l. 8 (grep 2026-12-22) | Dono: publicar (ADR-004) e pôr a URL na Play Console. Código: preencher `kUrlPoliticaPrivacidade` com a URL publicada antes de gerar o AAB e conferir que os três links abrem | sim |
| J-05 | Identificação do controlador e canal do titular | ⚠️ preenchido (2026-12-22) | LGPD art. 9º, III e IV; Res. CD/ANPD 2/2022 art. 11, §1º [4]; Play [2] (nome da ficha + contato de privacidade) | Política item 1 e seção de exclusão: "Mozart Labs" + `mozartlabs.suporte@gmail.com` | Atende à Play se o nome for idêntico ao da ficha. Recomendado, sem bloquear: se a conta da Play ou o app forem de um MEI, acrescentar o CNPJ no item 1 (identificação mais firme do controlador). INCERTO se nome de fantasia sem CNPJ basta para o art. 9º, III: tema para advogado se houver questionamento | não |
| J-06 | Prazo de resposta aos pedidos | ⚠️ | LGPD art. 18, §§3º-5º e art. 19, II [3]; Res. 2/2022 art. 14 [4]; regulamento de direitos dos titulares da ANPD: ainda em elaboração na agenda 2025-2026 (consulta de 2026-12-20, sem texto publicado encontrado: INCERTO, verificar) [5] | RN-026; Política item 7 e seção de exclusão | Prometer **até 15 dias** (exclusão por e-mail: contados da confirmação do titular) | não |
| J-27 | Prova de identidade no pedido por e-mail | ✅ definido / ⚠️ procedimento | LGPD art. 18, §3º (requerimento do titular) e §4º, II (resposta com razões); art. 46 (apagar a conta de outra pessoa por pedido falso seria incidente) [3] | Política, seção de exclusão (2026-12-20); `PARECERES.md` 2026-12-20 | Pedido vindo do e-mail da conta + confirmação enviada a esse e-mail (o remetente pode ser falsificado; a resposta vai à caixa real). Outro e-mail: não confirmar se a conta existe. Sem e-mail e sem senha: responder com as razões em 15 dias. Ter o roteiro de atendimento pronto antes do 1º pedido | não (pronto antes do 1º pedido) |
| J-07 | Exportação por e-mail (P13) | ✅ desenho / ⚠️ procedimento | LGPD art. 18, II e V; art. 19, §2º, I e §3º [3] | RN-026 | JSON + texto legível; só ao e-mail da conta. Falta o procedimento técnico (encaminhado) | não (ter pronto antes do 1º pedido) |
| J-08 | Outros aparelhos após a exclusão (P24) | ✅ desenho e implementação (T-280) / ⚠️ casos residuais (J-28) | LGPD art. 15-16 [3] | DECISOES P24 (a); RN-025 "outro aparelho": feito em 2026-12-20 (`auth_gate.dart`, `exclusao_conta.dart`) | Conferir na revisão completa | não |
| J-26 | Texto da P24 na Política | ✅ texto (2026-12-22) / ⚠️ depende do build | LGPD art. 6º, VI e art. 9º, II [3]; Play [1][2] | Política, "O que pode ficar" e item 6: marcas removidas; textos (a) e (b) do T-391 com o T-389 (outra conta conectada: apaga pasta e fotos de A, fica só a cópia das receitas) e o T-409 (login encerrado antes da conferência: nada é apagado). Sem a palavra "raros", porque o SEC-LB-07 (T-411) ainda não diz qual caso é o comum | Código: o AAB enviado à Play precisa ter o T-389; sem ele, o texto promete apagar pasta e fotos que ficariam. Se o T-411 mudar a regra (SEC-LB-07, opção b), revisar o texto | sim, até o T-389 estar no AAB |
| J-28 | Cópia local de conta excluída que fica no aparelho (T-372: outra conta já conectada; T-373: login encerrado antes da conferência) | ⚠️ | LGPD art. 16 ("limites técnicos"), art. 6º, III e VI [3] | `auth_gate.dart` l. 83-86; RN-025 (lacunas aceitas BAIXO); T-389 (DONO, a implementar; ainda PENDENTE em REGRAS.md l. 680-683 na leitura de 2026-12-22); T-409 (feito) | Retenção aceitável: área privada do app, invisível para outra conta e sem acesso do desenvolvedor; informada na Política (J-26). Com o T-389, no caso T-372 fica só a cópia das receitas no banco local. Analista: registrar a decisão do T-389 na RN-025 | não |
| J-29 | Backup automático do Android (T-388, SEC-LB-04) | ✅ desligado (DONO, 2026-12-20); frase do parecer T-388 aplicada na Política, item 2 (2026-12-22) | LGPD art. 6º, III e VI, art. 9º, II, art. 16 [3]; CDC art. 6º, III; Play [2]; Auto Backup do Android (consulta de 2026-11-02, `Controle de Financas/docs/juridico/ALLOW-BACKUP.md`) | `AndroidManifest.xml` l. 10-12 (`allowBackup="false"`, `fullBackupContent`, `dataExtractionRules`); `res/xml/backup_rules.xml` e `data_extraction_rules.xml` (cloud-backup e device-transfer excluem tudo); REGRAS "Sem backup do Android" | Nada vai para o Drive, e a conta excluída não volta por backup. "Não enviamos para a nuvem" e "desinstalar apaga" ficam exatos. Pendência do dono (recomendada, não obrigatória): incluir na Política a frase do parecer T-388 (PARECERES 2026-12-20) sobre a perda de fotos, rascunho, unidades e progresso na troca de celular. Conferência técnica do AAB e da transferência entre aparelhos: revisor-seguranca | não |
| J-09 | API Gemini: público menor de 18 anos | ➖ | Termos da API Gemini [6] | IA desligada no lançamento (RN-027) | Volta como PP-06 na descoberta do plano pago | não (lançamento) |
| J-10 | Política de Conteúdo gerado por IA da Play (relato no app) | ➖ | Play [7][8] | o build de lançamento não gera conteúdo com IA | Volta no plano pago (IA-02, T2) | não (lançamento) |
| J-11 | Gemini **gratuito** usa o conteúdo | ➖ | Termos Gemini [6] | IA desligada | Decidir o plano do Gemini na descoberta do plano pago (IA-07) | não (lançamento) |
| J-12 | Transferência internacional | ⚠️ | LGPD art. 33, IX, com art. 7º, V [3] (conferido em 2026-12-22); Termos de Tratamento de Dados do Firebase [15] (21/08/2024) não citam LGPD/ANPD | Firebase Auth só EUA; Gemini ➖; Política item 5 (2026-12-22) cita os países e o art. 33, IX, sem afirmar cláusulas da ANPD | Recomendado: aceitar os Termos de Tratamento de Dados no console do Firebase. Se o Google publicar cláusulas da ANPD para o Firebase, pode-se citar na Política | não |
| J-13 | Agente de pequeno porte (simplificações) | ✅ | Res. CD/ANPD 2/2022 arts. 2º-4º e 11 [4] | sem larga escala, sem dado sensível | Dispensa de encarregado; canal obrigatório (J-05) | não |
| J-14 | Aviso de IA e segurança alimentar | ➖ parte IA / ✅ modo local | CDC art. 6º, III; art. 9º; art. 14; art. 51, I [9] | sem IA, o assistente só repete a receita ou diz "a receita não informa" (RN-003 partes 1-2); recusas locais e aviso P15 (RN-004) seguem valendo | Aviso T1 só volta com o plano pago. No lançamento, nada a acrescentar | não |
| J-15 | Formulário de Segurança dos dados (Play) | ⚠️ conteúdo definido, não preenchido | Play [1][2][11]; Firebase [12] | `DADOS-PESSOAIS.md` | Preencher conforme o quadro "Segurança dos dados (lançamento)" abaixo. Conferência técnica: revisor-seguranca | sim |
| J-16 | Guarda de registros de acesso (Marco Civil art. 15) | ⚠️ | Obriga provedor **pessoa jurídica** com fins econômicos [10] | dono pessoa natural, app gratuito, sem backend no lançamento | Hoje provavelmente não obriga (INCERTO para MEI ou se monetizar: advogado) | não |
| J-17 | Dados locais compartilhados entre contas no mesmo aparelho | ⚠️ | LGPD art. 6º, VII e art. 46 | pergunta 21 | Opção (a) (por conta) recomendada | não |
| J-18 | Provedor de IA reserva (OpenAI) no código | ➖ | LGPD art. 9º, V | `backend/` não é hospedado nem chamado no lançamento | Decidir no plano pago | não (lançamento) |
| J-19 | Filtros de segurança do Gemini | ➖ | Termos Gemini [6] | IA desligada | Fazer antes de ligar o plano pago (IA-03) | não (lançamento) |
| J-20 | Revisor da Play consegue usar a IA | ➖ | Blog Android Developers, ago/2026 | não há IA no build | Plano pago: conta de teste com acesso total (IA-04) | não (lançamento) |
| J-21 | Termos de Uso | ⚠️ não existem | CDC art. 6º, III; art. 54, §4º [9] | — | Recomendado, sem urgência: sem IA e sem cobrança, a Política basta para a Play. Passam a ser necessários com o plano pago (assinatura, IA, T4) | não |
| J-22 | Reconhecimento de fala do sistema (speech_to_text) coberto na Política | ✅ (rascunho) | LGPD art. 9º, I, V e VII [3]; Android: o serviço padrão "provavelmente envia o áudio a servidores remotos" [13] | `recipe_details_page.dart` l. 672-679 (sem `onDevice`); Política item 2 reescrito em 2026-12-14 | Política diz: microfone só com o assistente ligado; serviço de voz do aparelho (em geral Google) pode processar no aparelho ou nos servidores dele, sob a política do fornecedor; app não grava nem guarda áudio nem texto | não |
| J-23 | Ficha da Play e questionários sobre IA | ⚠️ a preencher | CDC art. 37 (publicidade enganosa) [9]; Play, metadados e política de IA [7][8] | build sem IA generativa; interpretador local por regras | Ficha sem "IA", "inteligência artificial", "Gemini" nem plano pago (o T6 não é usado). Onde a Console perguntar se o app gera conteúdo com IA generativa: **não**. Redação atual da pergunta: INCERTO, conferir na própria Console. "Compras no app": não. Anúncios: não | não (vira sim se a ficha prometer IA) |
| J-24 | Trava da IA no build de lançamento | ✅ código / ⚠️ build | RN-027; coerência entre Política, formulário e app (Play [2]) | `recipe_assistant_service.dart` l. 80-109 e 218-219 (`ASSISTANT_AI_ENABLED`, padrão desligado); `assets/config/` e `flutter_dotenv` removidos | Gerar o AAB **sem** `--dart-define=ASSISTANT_AI_ENABLED=true`. Se o build ligar a IA, Política e formulário ficam falsos e voltam J-09, J-10, J-20 | sim, se o build ligar a IA |
| J-25 | Idade mínima, público-alvo e ECA Digital | ⚠️ não analisado | LGPD art. 14 [3]; ECA Digital (Lei 15.211/2025, em vigor desde 17/03/2026; INCERTO: conferir texto e Decreto 12.880/2026) | cadastro livre, sem idade; Política item 9 (2026-12-22): "não é feito para crianças; menor de 18, com conhecimento dos pais" (texto provisório) | Sem IA, a idade 18+ do Gemini deixa de existir. Na revisão completa: público-alvo na Play Console (13+ coerente com o item 9) e análise do ECA Digital; se mudar, atualizar o item 9 e a data | a decidir na revisão completa |

## Segurança dos dados (lançamento) — proposta para a Play Console
Base: código em 2026-12-14 (lockfile: `firebase_auth`, `cloud_firestore`, `firebase_core`, `speech_to_text`,
`flutter_tts`; sem analytics, crash, anúncios, `firebase_installations` nem `flutter_dotenv`). Conferência técnica do
revisor-seguranca antes de enviar.

| Tipo de dado (categoria da Play) | Coletado | Compartilhado | Obrigatório | Finalidade | Origem |
|---|---|---|---|---|---|
| Informações pessoais > Endereço de e-mail | sim | não | sim | Funcionalidade do app; Gerenciamento da conta | D1 |
| Informações pessoais > IDs do usuário (UID do Firebase) | sim | não | sim | Funcionalidade do app; Gerenciamento da conta | D3 |
| Atividade no app > Outros conteúdos gerados pelo usuário (receitas) | sim | não | sim | Funcionalidade do app | D5 |
| IP e user agent no login (Firebase Auth, segurança) | INCERTO: a Play não tem categoria "endereço IP"; o Firebase deixa a decisão ao desenvolvedor [12]. Conservador: "IDs de dispositivo ou outros IDs" com finalidade "Prevenção de fraudes, segurança e conformidade" | não | sim | segurança | D4 |
| Fotos, rascunho, unidades, progresso | **não** (ficam só no aparelho; processamento local não se declara [11]) | — | — | — | D6, D7 |
| Áudio / gravações de voz | **não**, pelo app: o app não transmite o áudio; quem pode enviar é o serviço de voz do sistema [13], como no teclado por voz. INCERTO (a Play não trata o caso [11]). Alternativa conservadora: "Gravações de voz ou som", coletado, processado de forma efêmera, opcional, Funcionalidade do app | não | — | — | D8 |
| Texto enviado à IA, relatos, IP no backend | **não** (➖ no lançamento) | — | — | — | D9-D11, D13 |

Outras respostas: dados criptografados em trânsito: **sim**; o usuário pode pedir exclusão: **sim** (no app + URL da
seção "Como excluir sua conta" da Política, com âncora, J-02); compartilhamento com terceiros: **nenhum** (o Google/Firebase é prestador de serviço); URL da
Política: a publicada (J-04).
O que muda em relação à versão anterior deste checklist: **sai** "texto enviado à IA" (e relatos e IP do backend);
**entra** a decisão explícita sobre áudio do reconhecimento de voz e sobre o IP do login.

## Não analisado nesta rodada (revisão completa antes de publicar)
Licenças open source (lockfile, `third_party/speech_to_text`), origem e licença das 13 imagens prontas e do ícone,
ECA Digital e idade (J-25), acessibilidade (LBI art. 63), MEI/ocupação (só se monetizar), conferência funcional da
exclusão no app (J-01).

## Fontes (consultadas em 2026-12-13; [11]-[13] em 2026-12-14; [1], [5] e [14] em 2026-12-20)
1. Google Play, requisitos de exclusão de conta: https://support.google.com/googleplay/android-developer/answer/13327111
2. Google Play, política de Dados do usuário: https://support.google.com/googleplay/android-developer/answer/10144311
3. LGPD (Lei 13.709/2018): https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm
4. Res. CD/ANPD 2/2022 (texto conferido em reprodução, DOU fora do ar na consulta: conferir): https://www.in.gov.br/en/web/dou/-/resolucao-cd/anpd-n-2-de-27-de-janeiro-de-2022-376562019 · https://www.normasbrasil.com.br/norma/resolucao-2-2022_426801.html
5. ANPD, agenda regulatória ("Direitos dos titulares" em elaboração): https://www.gov.br/anpd/pt-br/assuntos/regulacao/agenda-regulatoria-1
6. Termos adicionais da API Gemini (vigência 23/03/2026): https://aistudio.google.com/docs/terms
7. Google Play, Conteúdo gerado por IA: https://support.google.com/googleplay/android-developer/answer/13985936
8. Google Play, entendendo a política de IA (escopo): https://support.google.com/googleplay/android-developer/answer/14094294
9. CDC (Lei 8.078/1990): https://www.planalto.gov.br/ccivil_03/leis/l8078compilado.htm
10. Marco Civil (Lei 12.965/2014): https://www.planalto.gov.br/ccivil_03/_ato2011-2014/2014/lei/l12965.htm
11. Google Play, seção Segurança dos dados ("coletar" = transmitir do app para fora do aparelho; processamento só local não se declara; categoria "Gravações de voz ou som"): https://support.google.com/googleplay/android-developer/answer/10787469
12. Firebase, divulgação de dados para a Play (Auth: IP e user agent; Firestore: user agent): https://firebase.google.com/docs/android/play-data-disclosure
13. Android, `SpeechRecognizer`: https://developer.android.com/reference/android/speech/SpeechRecognizer
15. Firebase, Termos de Tratamento de Dados (consulta de 2026-12-22; modificados em 21/08/2024; sem LGPD/ANPD): https://firebase.google.com/terms/data-processing-terms
14. Firebase, Privacidade e segurança (Auth: dados apagados de sistemas ativos e de backup em até 180 dias após a exclusão do usuário; IP do login guardado "por algumas semanas"): https://firebase.google.com/support/privacy
