// RN-006 / RN-027 (dono, 2026-12-14): o lançamento sai sem IA. O gratuito
// nunca chama o backend, mesmo com URL configurada e confiança local baixa.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  late int chamadas;
  late http.Client original;

  RecipeAssistantContext contexto(List<String> passos) => RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['farinha', 'ovos'],
        instructions: passos,
        currentStepIndex: 0,
      );

  setUp(() {
    chamadas = 0;
    original = RecipeAssistantService.client;
    RecipeAssistantService.client = MockClient((request) async {
      chamadas++;
      return http.Response(
        jsonEncode({'action': 'recipe_info', 'stepIndex': 0, 'responseText': 'Resposta da IA.', 'confidence': 0.9}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    RecipeAssistantService.resolveBackendUrlOverride = 'http://backend.invalid/api/assistant/interpret';
  });

  tearDown(() {
    RecipeAssistantService.client = original;
    RecipeAssistantService.resolveBackendUrlOverride = '';
    RecipeAssistantService.aiEnabledOverride = null;
  });

  test('build padrão: IA desligada', () {
    expect(RecipeAssistantService.aiEnabledByBuild, isFalse);
    expect(RecipeAssistantService.resolveBackendUrl(), isEmpty);
  });

  test('gratuito: receita sem tempo responde "não informa" e não chama o backend', () async {
    final r = await RecipeAssistantService().interpretWithContext(
      transcript: 'quanto tempo leva?',
      context: contexto(const ['Misture tudo.', 'Leve ao forno.']),
    );
    expect(r.responseText, contains('não informa'));
    expect(chamadas, 0);
  });

  test('gratuito: fala que o local não entende também não chama o backend', () async {
    final r = await RecipeAssistantService().interpretWithContext(
      transcript: 'posso trocar a farinha por fubá?',
      context: contexto(const ['Misture tudo.']),
    );
    expect(r.responseText, isNot('Resposta da IA.'));
    expect(chamadas, 0);
  });

  test('L3 gratuito: das alternativas, fica a de maior confiança local', () async {
    final (usada, r) = await RecipeAssistantService().interpretAlternatives(
      transcripts: const ['blá blá xyz', 'quanto tempo leva?'],
      context: contexto(const ['Misture tudo.', 'Asse por 40 minutos.']),
    );
    expect(usada, 'quanto tempo leva?');
    expect(r.responseText, contains('40 minutos'));
    expect(chamadas, 0);
  });

  test('L3 gratuito abaixo do limite: fica a de maior confiança, sem chamar o backend', () async {
    final (usada, r) = await RecipeAssistantService().interpretAlternatives(
      transcripts: const ['blá blá xyz', 'quanto tempo leva?'],
      context: contexto(const ['Misture tudo.']),
    );
    expect(r.confidence, lessThan(0.75));
    expect(usada, 'quanto tempo leva?');
    expect(r.responseText, contains('não informa'));
    expect(chamadas, 0);
  });

  test('plano pago (build com ASSISTANT_AI_ENABLED): confiança baixa consulta o backend', () async {
    RecipeAssistantService.aiEnabledOverride = true;
    final r = await RecipeAssistantService().interpretWithContext(
      transcript: 'posso trocar a farinha por fubá?',
      context: contexto(const ['Misture tudo.']),
    );
    expect(chamadas, 1);
    expect(r.responseText, 'Resposta da IA.');
  });
}
