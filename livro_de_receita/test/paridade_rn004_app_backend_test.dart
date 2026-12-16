// Testador 2026-12-15: paridade RN-004 entre o interpretador local (app) e o
// backend (risco sem cobertura do relatório de 2026-12-14).
// 1) Os mesmos casos de test/fixtures/paridade_rn004.json rodam aqui e em
//    backend/test/paridade-rn004-app.test.js (comportamento).
// 2) As expressões regulares copiadas nos dois lados têm de ser iguais (fonte).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const aviso = 'Antes de servir, corte um pedaço';
  final fixture = jsonDecode(File('test/fixtures/paridade_rn004.json').readAsStringSync()) as Map<String, dynamic>;

  RecipeAssistantIntent pergunta(List<String> passos, String fala, {bool cozinhando = false}) =>
      LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Teste',
        ingredients: const ['farinha'],
        instructions: passos,
        currentStepIndex: 0,
        mode: cozinhando ? RecipeAssistantModes.passos : null,
      )).interpret(fala);

  String ler(String passo) => pergunta(['Tempere.', passo], 'próximo passo', cozinhando: true).responseText;

  group('RN-004 T-337 lombo/pernil (mesma lista do backend)', () {
    for (final passo in (fixture['carne_sem_aviso'] as List).cast<String>()) {
      test('sem aviso: "$passo"', () => expect(ler(passo), isNot(contains(aviso))));
    }
    for (final passo in (fixture['carne_com_aviso'] as List).cast<String>()) {
      test('com aviso: "$passo"', () => expect(ler(passo), contains(aviso)));
    }
  });

  group('RN-004 recusa por tema (_foodSafetyIntent = topicRefusal)', () {
    const assunto = {
      'validade': 'Sobre validade e conservação de comida eu não dou orientação',
      'saude': 'Sobre saúde e restrições alimentares eu não dou orientação',
    };
    for (final caso in (fixture['recusa_tema'] as List).cast<Map<String, dynamic>>()) {
      final fala = caso['fala'] as String;
      final recusa = caso['recusa'] as String?;
      test('"$fala" → ${recusa ?? 'sem recusa'}', () {
        final r = pergunta((caso['passos'] as List).cast<String>(), fala).responseText;
        if (recusa == null) {
          expect(r, isNot(startsWith('Sobre ')));
        } else {
          expect(r, startsWith(assunto[recusa]!));
        }
      });
    }
  });

  group('fonte: expressões copiadas iguais no app e no backend', () {
    final app = File('lib/assistant/local_recipe_interpreter.dart').readAsStringSync();
    final back = File('backend/src/foodSafety.js').readAsStringSync();

    String js(String nome) {
      final m = RegExp('const $nome =\\s*/(.+)/g?;').firstMatch(back);
      expect(m, isNotNull, reason: 'backend sem $nome');
      return m!.group(1)!;
    }

    // Strings r'...' do app que começam com o prefixo dado
    String dart(String prefixo) {
      final i = app.indexOf("r'$prefixo");
      expect(i, greaterThanOrEqualTo(0), reason: 'app sem $prefixo');
      return app.substring(i + 2, app.indexOf("'", i + 2));
    }

    test('RISKY_MEAT = regex de carne do _cookingNote', () {
      expect(dart(r'\b(frangos?|galinhas?'), js('RISKY_MEAT'));
    });
    test('STORAGE = gatilhos de validade do _foodSafetyIntent', () {
      expect(dart(r'\b(validade|'), js('STORAGE'));
    });
    test('RECIPE_FALSE_TRIGGERS = falsos gatilhos do _foodSafetyIntent', () {
      expect(dart(r'\b(pre ?)?(reaquec'), js('RECIPE_FALSE_TRIGGERS'));
    });
    test('HEALTH = saúde do _foodSafetyIntent (u.has põe \\b(...)\\b)', () {
      final appHealth = dart('alergi');
      expect('\\b(${appHealth.replaceFirst(RegExp(r'\\b$'), '')})\\b', js('HEALTH'));
    });
    test('LASTS_VERB e LASTS_CONTEXT = "dura" com contexto de conservação', () {
      expect(dart(r'\b(dura|'), js('LASTS_VERB'));
      expect('\\b(${dart('geladeira|')})\\b', js('LASTS_CONTEXT'));
    });
  });
}
