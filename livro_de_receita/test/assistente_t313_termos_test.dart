// T-313: termos do aviso de cozimento iguais no app e no backend
// ("carne bovina/suína moída", "lombinho").
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const aviso = 'Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro.';

  String lerPasso1(String passo) => LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Teste',
        ingredients: const ['carne'],
        instructions: ['Separe os ingredientes.', passo],
        currentStepIndex: 0,
        mode: RecipeAssistantModes.passos,
      )).interpret('próximo passo').responseText;

  for (final passo in [
    'Refogue a carne bovina moída por 10 minutos.',
    'Refogue a carne suína moída por 10 minutos.',
    'Asse o lombinho por 40 minutos.',
  ]) {
    test('aviso em "$passo"', () {
      final r = lerPasso1(passo);
      expect(r, contains(passo.substring(0, 15)));
      expect(r, contains(aviso));
    });
  }

  test('"pimenta moída" continua sem aviso', () {
    expect(lerPasso1('Refogue a cebola com pimenta moída.'), isNot(contains(aviso)));
  });

  String responder(String fala, List<String> passos) => LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Teste',
        ingredients: const ['farinha'],
        instructions: passos,
        currentStepIndex: 0,
        mode: RecipeAssistantModes.passos,
      )).interpret(fala).responseText;

  group('recusa por tema igual ao backend', () {
    test('BUG-L44: "fica bom até quando?" recusa mesmo com "tomate" num passo', () {
      expect(responder('fica bom até quando?', ['Pique o tomate.']), contains('validade'));
    });
    test('BUG-L45: "quantos dias posso guardar?" recusa mesmo com "2 dias" num passo', () {
      expect(responder('quantos dias posso guardar?', ['Deixe marinar por 2 dias.']), contains('validade'));
    });
    test('BUG-L46: perguntas da receita com palavra de gatilho não são recusa', () {
      for (final fala in ['a manteiga tem que estar dura, direto da geladeira?', 'posso reaquecer o forno?', 'o que sobrou de farinha eu uso onde?']) {
        expect(responder(fala, ['Asse por 40 minutos.']), isNot(contains('não dou orientação')), reason: fala);
      }
    });
    test('BUG-M4-10 segue: gatilho que está no passo é pergunta da receita', () {
      expect(responder('quantos dias fermenta?', ['Deixe fermentar por 2 dias.']), isNot(contains('não dou orientação')));
    });
  });

  test('lombo de bacalhau não recebe o aviso de carne (como no backend)', () {
    expect(lerPasso1('Asse o lombo de bacalhau por 20 minutos.'), isNot(contains(aviso)));
  });

  test('T-322: lombo/pernil de cordeiro e lombo bovino sem aviso de porco; lombo e pernil sim', () {
    for (final nome in ['lombo de cordeiro', 'pernil de cordeiro', 'lombo de carneiro', 'lombo bovino']) {
      expect(lerPasso1('Asse o $nome por 40 minutos.'), isNot(contains(aviso)), reason: nome);
    }
    expect(lerPasso1('Asse o lombo por 40 minutos.'), contains(aviso));
    expect(lerPasso1('Asse o pernil por 40 minutos.'), contains(aviso));
    // SEC-T285-02: a exceção exige a palavra inteira
    expect(lerPasso1('Asse o lombo de boizinho por 40 minutos.'), contains(aviso));
    expect(lerPasso1('Asse o lombo de porco por 40 minutos.'), contains(aviso));
  });

  test('SEC BAIXO-1: carne moída escrita com "de boi" ou de cordeiro recebe o aviso', () {
    for (final nome in ['carne de boi moída', 'cordeiro moído', 'carne de porco moída', 'carne bovina moída']) {
      expect(lerPasso1('Grelhe a $nome por 3 minutos.'), contains(aviso), reason: nome);
    }
  });

  test('T-337: lombo/pernil de boi, vaca, novilho, vitela e bovino sem aviso; de porco ou sozinhos com', () {
    for (final nome in [
      'lombo do boi', 'lombo de vaca', 'lombo da vaca', 'lombo de novilho', 'lombo bovino', 'pernil bovino',
      'pernil de vitela', 'pernil de boi', 'pernil do cordeiro', 'lombo do bacalhau', 'lombos de vaca', 'pernis bovinos',
    ]) {
      expect(lerPasso1('Asse o $nome por 40 minutos.'), isNot(contains(aviso)), reason: nome);
    }
    for (final nome in ['lombo', 'lombo de porco', 'lombo suíno', 'pernil', 'pernil suíno', 'pernil de porco', 'lombo à mineira', 'lombos', 'pernis']) {
      expect(lerPasso1('Asse o $nome por 40 minutos.'), contains(aviso), reason: nome);
    }
    // A exceção vale só para aquela ocorrência
    expect(lerPasso1('Asse o lombo de boi com linguiça por 1 hora.'), contains(aviso));
  });
}
