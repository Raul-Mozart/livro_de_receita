# Checklist jurídico — Livro de Receitas

Atualizado em 2026-12-14 (escopo: exclusão de conta, exportação, Política de Privacidade, assistente com IA / T-200).
Base legal e políticas consultadas em 2026-12-13 e 2026-12-14. Não sou advogado. Itens não analisados nesta rodada: no fim.
Detalhe da IA (T-200), opções de idade e textos: `AVALIACAO-T200-IA.md` (IDs IA-01 a IA-14).
Legenda: ✅ ok · ⚠️ atenção · ❌ risco. "Bloqueia" = bloqueia a publicação na Google Play.

**Veredito desta rodada: NÃO APTO** (esperado: exclusão de conta, página web e Política ainda não existem).

| ID | Item | Situação | Fundamento | Evidência | Ação | Bloqueia |
|---|---|---|---|---|---|---|
| J-01 | Exclusão de conta **pelo app** | ❌ desenho ✅, código pendente | Google Play, exclusão de conta [1]; LGPD art. 18, VI [3] | RN-025 / P1; menu da tela inicial ao lado de "Sair" | Implementar RN-025. Desenho conforme: caminho visível, apaga conta **e** dados (desativar/"congelar" não vale [2]), ordem receitas → conta → aparelho | sim |
| J-02 | Exclusão **por link na web** | ❌ não existe | Play [1]: link funcional, nome do app/desenvolvedor igual ao da ficha, passos em destaque, pedido sem reinstalar o app; link também no formulário de Segurança dos dados | RN-025, caso de borda "página web" | Arquiteto escolhe o formato (A: página com login que apaga na hora; B: página com instruções + pedido por e-mail, prazo de até 15 dias). Textos prontos em `PARECERES.md` | sim |
| J-03 | Retenção depois da exclusão informada | ⚠️ | Play [1][2]: informar retenção (segurança, fraude, obrigação legal); LGPD art. 16 [3] | `DADOS-PESSOAIS.md` D1-D4, D9, D12 | Política e página web dizem: backups do Firebase até 180 dias; IP de login algumas semanas; conteúdo já enviado ao Gemini gratuito fica com o Google; registro mínimo do pedido | sim (vai na Política) |
| J-04 | Política de Privacidade publicada (URL na Play Console **e** link/texto dentro do app) | ❌ não existe | Play, Dados do usuário [2]; LGPD art. 9º [3] | nenhum link no app (`lib/`) | Publicar `POLITICA-PRIVACIDADE.md` (rascunho criado) numa URL pública; link na tela de login/cadastro e no menu | sim |
| J-05 | Identificação do controlador e canal do titular | ❌ | LGPD art. 9º, III e IV; Res. CD/ANPD 2/2022 art. 11, §1º (sem encarregado, mas com canal) [4]; Play [2] (contato de privacidade) | — | Definir nome do responsável (e CNPJ, se MEI) e um e-mail de contato dedicado; preencher na Política | sim |
| J-06 | Prazo de resposta aos pedidos | ⚠️ | LGPD art. 19, II: 15 dias para declaração completa [3]; pequeno porte: prazo em dobro (Res. 2/2022 art. 14) [4]; regulamento de direitos dos titulares da ANPD ainda não publicado (INCERTO: verificar) [5] | RN-026 sem prazo | Prometer **até 15 dias** (não usar o dobro: é simples cumprir e evita discussão). Confirmação de recebimento no mesmo dia útil, se possível | não |
| J-07 | Exportação por e-mail (P13) | ✅ desenho / ⚠️ procedimento | LGPD art. 18, II e V; art. 19, §2º, I e §3º (formato que permita reutilizar) [3] | RN-026 | Gerar JSON (reutilizável) + texto legível; enviar só ao e-mail da conta; não confirmar a existência de conta a terceiros. Falta o **procedimento técnico** para gerar a cópia em até 15 dias (encaminhado) | não (ter pronto antes do 1º pedido) |
| J-08 | Outros aparelhos após a exclusão (P24) | ✅ | LGPD art. 15-16 [3] | DECISOES pergunta 24, opção (a) | Coerente. Definir se fotos/rascunho/progresso do outro aparelho também são apagados (analista) | não |
| J-09 | API Gemini: público menor de 18 anos | ❌ | Termos da API Gemini [6]: proibido usar em app "direcionado ou com probabilidade de ser acessado" por menores de 18 | app de receitas sem idade mínima; cadastro livre | Dono decide entre (a) app 18+, (b) outro provedor/contrato, (c) IA só para quem confirmou 18+, (d) lançar sem IA (detalhe em `AVALIACAO-T200-IA.md`, IA-06). ECA Digital em vigor desde 17/03/2026 (IA-14) | sim |
| J-10 | Política de Conteúdo gerado por IA da Play | ❌ relato não existe | Play: apps de IA generativa precisam de relato **dentro do app**, sem sair dele [7][8]. Escopo INCERTO; tratar como dentro | nenhum "Relatar" em `lib/` (2026-12-14) | "Relatar resposta" no menu do assistente, enviado pelo próprio app (abrir app de e-mail não atende). Textos: IA-02/T2 | sim (com IA ligada) |
| J-11 | Gemini **gratuito** usa o conteúdo | ⚠️ | Termos Gemini [6]: no gratuito o Google usa entradas e saídas para melhorar produtos, com revisão humana, e pede para não enviar dado pessoal; LGPD art. 9º, V | `config.js`, `providers.js` | Preferível plano pago (sem uso para treino). Se ficar no gratuito: dizer na Política e no aviso do assistente; nunca enviar e-mail/UID ao Gemini | sim (divulgação); plano pago: não |
| J-12 | Transferência internacional | ⚠️ | LGPD art. 33 [3]; cláusulas-padrão da ANPD (Res. CD/ANPD 19/2024, INCERTO: conferir número) | Auth só EUA; Gemini EUA/global | Aceitar os Termos de Tratamento de Dados no console do Firebase; Política informa os países. Garantia formal para Firebase/Gemini: INCERTO, conferir | não |
| J-13 | Agente de pequeno porte (simplificações) | ✅ | Res. CD/ANPD 2/2022 arts. 2º-4º e 11 [4] | sem larga escala, sem dado sensível | Dispensa de encarregado; canal obrigatório (J-05). Rever se crescer muito ou se houver público infantil | não |
| J-14 | Aviso de IA e segurança alimentar (T-200, RN-004) | ⚠️ regras ✅, aviso pendente | CDC art. 6º, III; art. 9º (informar risco à saúde); art. 14; art. 51, I (cláusula que exonera é nula) [9]; Termos Gemini: não usar para aconselhamento médico [6] | RN-003, RN-004 (pós-filtro `foodSafety.js`), P3, P15; nenhum aviso em `lib/` (2026-12-14) | RN-004 está alinhada. Falta: aviso na 1ª ativação do assistente + seção nos Termos/Política (textos T1, T3, T4 em `AVALIACAO-T200-IA.md`). O aviso informa; não isenta de responsabilidade | sim (baixo custo, tema de saúde) |
| J-15 | Formulário de Segurança dos dados (Play) | ⚠️ | Play [1][2] | `DADOS-PESSOAIS.md` | Declarar: e-mail, IDs, conteúdo do usuário (receitas), texto enviado à IA; criptografia em trânsito; exclusão disponível + link web. Conferência técnica: revisor-seguranca | sim |
| J-16 | Guarda de registros de acesso (Marco Civil art. 15) | ⚠️ | Obriga provedor **pessoa jurídica** com atividade organizada, profissional e com fins econômicos [10] | dono pessoa natural, app gratuito | Hoje provavelmente não obriga (INCERTO para MEI ou se monetizar: advogado). Não guardar IP no backend além da janela do limite | não |
| J-17 | Dados locais compartilhados entre contas no mesmo aparelho | ⚠️ | LGPD art. 6º, VII (segurança) e art. 46 | pergunta 21 | Recomendo a opção (a) (por conta): rascunho de uma conta não aparece em outra e a exclusão fica completa | não |
| J-18 | Provedor de IA reserva (OpenAI) no código | ⚠️ | LGPD art. 9º, V | `providers.js` | Se ficar ativo em produção, entra na Política; senão, desligar | não |
| J-19 | Filtros de segurança do Gemini | ⚠️ | Termos Gemini: desenvolvedor define as configurações de segurança [6]; padrão Off nos modelos 2.5+ (aistudio.google.com/docs/safety-settings, 2026-12-14) | `providers.js` sem `safetySettings` | Definir filtros explícitos + bateria adversarial documentada (IA-03) | não (antes de lançar) |
| J-20 | Revisor da Play consegue usar a IA | ⚠️ | Blog Android Developers, ago/2026: contas de teste com acesso completo à IA | backend só no PC do dono (`ARQUITETURA.md`) | Backend hospedado com HTTPS + conta de teste em "Acesso ao app" (IA-04) | sim, se lançar com IA |
| J-21 | Termos de Uso | ⚠️ não existem | CDC art. 6º, III; art. 54, §4º [9] | — | Termos curtos com seção de IA (T4) e idade, se (a)/(c) | não (sim se (a)/(c)) |

## Não analisado nesta rodada (revisão completa antes de publicar)
Licenças open source (lockfile, `third_party/speech_to_text`), origem e licença das 13 imagens prontas e do ícone,
Termos de Uso completos, ECA Digital (Lei 15.211/2025) e idade mínima além da J-09, acessibilidade (LBI art. 63),
MEI/ocupação (se houver monetização), formulário de Segurança dos dados completo.

## Fontes (consultadas em 2026-12-13)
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
