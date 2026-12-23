# Dados pessoais — Livro de Receitas (registro das operações, LGPD art. 37)

Criado em 2026-12-13 pelo juridico, a partir do código (commit base `9bc3f74` + árvore de trabalho) e de
`docs/negocio/REGRAS.md`. Não sou advogado; isto é um mapeamento de conformidade, não um parecer jurídico.
Controlador: o desenvolvedor do app, identificado na Política como **Mozart Labs** (nome da ficha da Play; contato
`mozartlabs.suporte@gmail.com`; DONO, 2026-12-22). Se a conta da Play ou o app forem de um MEI, acrescentar o CNPJ
(CHECKLIST J-05). Enquadramento provável: agente de tratamento de pequeno porte (Res. CD/ANPD 2/2022, art. 2º),
sem tratamento de alto risco (não há larga escala nem dado sensível; ver CHECKLIST J-13).

**Atualização 2026-12-14 (RN-027, lançamento sem IA):** D9, D10, D11 e D13 ficam **INATIVOS** no lançamento. O
backend só é chamado em build com `--dart-define=ASSISTANT_AI_ENABLED=true` (`lib/assistant/recipe_assistant_service.dart`
l. 80-109 e 218-219); `assets/config/app.env` e `flutter_dotenv` saíram do app (`pubspec.yaml`/`pubspec.lock` sem
`dotenv`). Linhas guardadas para o plano pago futuro (T-333); reativar antes de ligá-lo. D8 revisto.

**Atualização 2026-12-20 (T-388, backup do Android desligado):** `AndroidManifest.xml` l. 10-12 (`allowBackup="false"`,
`fullBackupContent`, `dataExtractionRules`) e `res/xml/backup_rules.xml`/`data_extraction_rules.xml` excluem tudo do
backup na nuvem e da transferência entre aparelhos. D5 (cache local), D6 e D7 não vão mais para o Google Drive da
pessoa: perdem-se ao desinstalar, apagar os dados do app ou trocar de celular; as receitas voltam do Firestore no login.

**Atualização 2026-12-22 (Política final; T-389 e T-409):** T-389 (DONO, a implementar): conta A excluída com a conta
B já conectada → o app apaga `contas/<uid A>/` e as fotos de A; só a cópia de A no banco local do Firestore (D5)
fica até desinstalar. T-409 (feito): login recusado pelo servidor como sessão vencida → volta ao login sem apagar
nada (caso T-373). Nova linha D14 (visita à página da Política, Cloudflare). D12: provedor = Gmail.

Legenda de base legal (LGPD art. 7º): V = execução de contrato (uso do app que a pessoa pediu); IX = legítimo
interesse; II = cumprimento de obrigação legal. Nenhum dado sensível (art. 11) é coletado pelo app.

| # | Dado | Titular | Finalidade | Base legal | Origem | Onde fica (provedor, país) | Retenção e exclusão | Compartilhado com | Evidência |
|---|---|---|---|---|---|---|---|---|---|
| D1 | E-mail da conta | usuário | criar conta, entrar, recuperar senha, identificar pedidos de direitos (RN-026) | V | digitado no cadastro | Firebase Authentication (Google, só EUA) | enquanto a conta existir; apagado ao excluir a conta (RN-025); backups do Google: até 180 dias | Google (operador) | `lib/data/auth_service.dart`, `lib/pages/login_page.dart` |
| D2 | Senha | usuário | autenticação | V | digitada | Firebase Authentication (guarda só o hash; o app não grava) | idem D1 | Google (operador) | `auth_service.dart` |
| D3 | Identificador da conta (UID), datas de criação e último acesso | usuário | separar os dados de cada conta (`users/{uid}`) | V | gerado pelo Firebase | Firebase Authentication (EUA); UID também no caminho do Firestore | idem D1 | Google (operador) | `receita_repository.dart`, `firebase/firestore.rules` |
| D4 | Endereço IP e user agent no login | usuário | segurança e prevenção de abuso do login | IX | rede do aparelho | Firebase Authentication (EUA) | algumas semanas (política do Firebase) | Google (operador) | política do Firebase (link abaixo) |
| D5 | Receitas: nome, descrição, categoria, ingredientes, passos, datas, caminho da imagem | usuário (conteúdo ligado à conta) | guardar e sincronizar o livro de receitas | V | digitadas ou importadas por texto (RN-016) | Cloud Firestore `southamerica-east1` (São Paulo) + cache local no aparelho, sem limite de tamanho | até a pessoa excluir a receita (RN-019) ou a conta (RN-025); cópia em outro aparelho apagada quando o app percebe a exclusão (P24), exceto nos casos T-372/T-373 (fica até desinstalar; CHECKLIST J-28); o cache local não vai para o backup do Android (desligado, T-388; J-29) | Google (operador) | `lib/data/receita_repository.dart`, `firebase/firestore.rules`, `docs/FIREBASE.md` |
| D6 | Fotos das receitas (câmera ou cópia da galeria) | usuário | ilustrar a receita | V | câmera/galeria | **só no aparelho** (pasta do app); não vai à nuvem (T-041) | apagada ao excluir a receita, a conta ou desinstalar; em outro aparelho, pela P24, salvo T-373 (J-28); no caso T-372, apagada pelo T-389 (a implementar); sem backup do Android (T-388, J-29): perde-se ao desinstalar, apagar os dados do app ou trocar de celular (a receita volta com a imagem da categoria); a foto original da galeria não é tocada | ninguém | `lib/pages/cadastro_page.dart` (RN-018), `AndroidManifest.xml` l. 10-12, `res/xml/data_extraction_rules.xml` |
| D7 | Rascunho de receita, unidades salvas, progresso do preparo | usuário | conveniência no cadastro e no preparo | V | uso do app | **só no aparelho**, por conta em `<pasta do app>/contas/<uid>/` (P21, 2026-12-20) | apagados ao salvar/concluir, ao excluir a conta ou ao desinstalar; em outro aparelho, pela P24, salvo T-373 (J-28); no caso T-372, apagados pelo T-389 (a implementar); sem backup do Android, idem D6 (T-388, J-29) | ninguém | `lib/data/arquivos_da_conta.dart`, `cadastro_page.dart`, RN-017, RN-023 |
| D8 | Voz (áudio do microfone) → texto reconhecido; texto das respostas lido em voz alta | usuário (e quem falar perto) | transformar a fala em texto e responder por voz no assistente | V | microfone (`RECORD_AUDIO`), só com o assistente ligado | áudio: serviço de reconhecimento de voz **padrão do Android** (`SpeechRecognizer.createSpeechRecognizer`, sem `onDevice`; em geral, Google; às vezes o do fabricante). A documentação do Android diz que a implementação "provavelmente envia o áudio a servidores remotos" (fonte abaixo): pode sair do aparelho pelo serviço do sistema, não pelo app. Texto reconhecido: só na memória do app (interpretador local; nenhum arquivo nem envio no lançamento). Resposta: motor de voz (TTS) do sistema | app: não grava áudio nem guarda o texto (grep 2026-12-14: nenhuma escrita de transcrição em disco). Serviço do sistema: regras do fornecedor | nenhum operador do app. O serviço de voz do sistema é escolhido pelo usuário/aparelho e não é contratado pelo desenvolvedor | `lib/pages/recipe_details_page.dart` (l. 174, 672-679), `AndroidManifest.xml` (`RECORD_AUDIO`, `<queries>` `RecognitionService` e `TTS_SERVICE`), `third_party/speech_to_text` |
| D9 | **INATIVO no lançamento (RN-027; plano pago futuro).** Texto da fala (até 500 caracteres), histórico da conversa (12 falas), receita aberta (título, categoria, até 60 ingredientes e passos), marcações e passo atual | usuário | responder perguntas sobre a receita com IA | V | fala + receita aberta | backend próprio (hospedagem **a definir**) → API Gemini (Google, EUA/global). Backend não grava o pedido; log só de erro, sem conteúdo | backend: só durante o pedido. **Gemini plano gratuito: o Google guarda e usa o conteúdo para melhorar produtos, com revisão humana possível; o desenvolvedor não consegue apagar**. Plano pago: guardado por tempo limitado só para abuso e obrigação legal | Google (Gemini). OpenAI só se `AI_PROVIDER=openai` (hoje reserva no código) | `lib/assistant/recipe_assistant_service.dart` (l. 257-270), `backend/src/contract.js` (`sanitizeRequest`), `backend/src/providers.js` |
| D10 | **INATIVO no lançamento (RN-027).** IP do aparelho no backend | usuário | limite de uso da IA (RN-024) | IX | conexão | memória do backend (hospedagem a definir) | janela de 24 h; sem gravação em disco no código atual. INCERTO: logs da hospedagem | provedor de hospedagem (a definir) | `backend/src/security.js` (l. 29) |
| D11 | **INATIVO (plano pago futuro; P14 suspensa).** (futuro, P14) identificador da conta / token de login enviado ao backend | usuário | limite de uso por conta | IX | app | backend (a definir) | só contadores do limite; prazo a definir com o arquiteto | provedor de hospedagem | RN-024 (alteração decidida) |
| D12 | E-mails de pedidos do titular (cópia, exclusão, dúvidas) e o arquivo de exportação | usuário | atender direitos (LGPD art. 18) e comprovar o atendimento | II | e-mail do titular | caixa `mozartlabs.suporte@gmail.com` (Google/Gmail; país: INCERTO, serviço global) | registro mínimo (data, e-mail, pedido, o que foi feito) por até 5 anos (INCERTO: confirmar prazo com advogado); arquivo de exportação gerado apagado do computador logo após o envio | provedor de e-mail | RN-026, procedimento a criar |
| D13 | **INATIVO (plano pago futuro; relato não existe no lançamento).** (futuro, T-200) relato de resposta da IA: pergunta, resposta, motivo (errada/perigosa/ofensiva/outro), comentário opcional (até 300 caracteres), data. Sem e-mail e sem a receita inteira (UID só se o arquiteto precisar contra abuso) | usuário | moderar e corrigir o conteúdo da IA (política de IA da Google Play) | IX | "Relatar resposta" no menu do assistente, enviado pelo app | a definir pelo arquiteto (endpoint do backend ou Firestore; país do provedor) | até 90 dias depois de analisado; depois apagar | provedor escolhido | `AVALIACAO-T200-IA.md` IA-02, CHECKLIST J-10 |
| D14 | IP, data/hora e dados técnicos de quem visita a página da Política (não é dado do app) | qualquer visitante | entregar e proteger a página | IX | navegador do visitante | Cloudflare Pages (rede global; logs do provedor) | conforme a política da Cloudflare (INCERTO: prazo); sem Web Analytics, sem cookies nossos, sem formulário (ADR-004) | Cloudflare (operador) | `docs/arquitetura/ADR-004-politica-privacidade-web-exclusao-por-email.md`; Política item 4 |

Não coletado (confirmado no código em 2026-12-13): analytics, crash reporting, anúncios, localização, contatos,
pagamentos, telefone, login social. Permissões no manifesto principal: `RECORD_AUDIO`, `INTERNET` (a câmera abre pelo
`image_picker`, sem permissão declarada).

## Transferência internacional (LGPD art. 33)
- Firebase Authentication: só EUA (D1-D4). Firestore: região São Paulo, mas é serviço global do Google Cloud.
- Gemini (só plano pago futuro, inativo no lançamento): EUA/global. No plano gratuito do Gemini o Google usa os dados
  para fins próprios (não age só como operador).
- Garantia: o Google publica cláusulas-padrão da ANPD (controlador→operador), mas os Termos de Tratamento de Dados do
  Firebase (modificados em 21/08/2024, consulta de 2026-12-22) não citam LGPD, ANPD nem cláusulas brasileiras: não
  afirmar na Política que o Firebase adota as cláusulas da ANPD. Base usada na Política: art. 33, IX, com o art. 7º, V
  (transferência necessária à execução do serviço pedido pelo titular; texto conferido no Planalto em 2026-12-22).
  Recomendado, sem bloquear: aceitar os termos de tratamento de dados no console do Firebase (CHECKLIST J-12).
- Reconhecimento de voz do sistema (D8): pode enviar áudio ao exterior, mas pelo serviço do aparelho, não contratado
  pelo desenvolvedor; não é transferência feita pelo app. Informado na Política (item 2).

## Fontes (consultadas em 2026-12-13; as de D8 em 2026-12-14)
- Android, `SpeechRecognizer` ("likely to stream audio to remote servers"): https://developer.android.com/reference/android/speech/SpeechRecognizer
- Firebase, dados coletados pelos SDKs para a Segurança dos dados da Play (Auth: IP, user agent; Firestore: user agent): https://firebase.google.com/docs/android/play-data-disclosure
- Firebase, privacidade e retenção: https://firebase.google.com/support/privacy
- Termos da API Gemini (vigência 23/03/2026): https://aistudio.google.com/docs/terms
- Cláusulas-padrão LGPD do Google: https://business.safety.google/lgpd/terms/sccs/c2p
- Firebase, Termos de Tratamento de Dados (consulta de 2026-12-22; sem menção a LGPD/ANPD): https://firebase.google.com/terms/data-processing-terms
- LGPD, art. 33 (consulta de 2026-12-22): https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm
