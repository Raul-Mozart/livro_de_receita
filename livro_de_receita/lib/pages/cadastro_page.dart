import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:livro_de_receita/widgets/appbar_customizado.dart';
import 'package:livro_de_receita/models/receita.dart';
import 'package:livro_de_receita/models/ingrediente.dart';
import 'package:livro_de_receita/models/quantidade.dart';
import 'package:livro_de_receita/models/texto.dart';
import 'package:livro_de_receita/models/passo_preparo.dart';
import 'package:livro_de_receita/models/categoria.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';

class Cadastro extends StatefulWidget {
  final String? recipeId;
  // Categoria de origem da receita nova (P9 i): o "+" de uma página de categoria
  // passa a dela; o "+" da tela inicial não passa nenhuma (P20)
  final int? categoriaInicial;

  const Cadastro({super.key, this.recipeId, this.categoriaInicial});
  
  @override
  State<Cadastro> createState() => _CadastroState();
}

// Estado da tela de cadastro
class _CadastroState extends State<Cadastro> {
  // Chave para validação do formulário
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  int? _categoriaId;
  // T-285 (M5): depois de importar sem categoria, o campo já aparece marcado
  bool _marcarCategoria = false;
  // R-01 (T-172): recria o campo só quando a categoria muda por código
  // (rascunho, edição, importação); escolher no menu mantém o campo e o foco
  int _categoriaCampoVersao = 0;
  String? _imagemAsset;
  DateTime? _dataCadastroOriginal;
  final List<Ingrediente> _ingredientes = [];
  final List<PassoPreparo> _passos = [];
  List<Categoria> _categorias = [];
  Set<String> _unidadesSalvas = {}; // Histórico de unidades salvas
  final List<Map<String, String>> _imagensDisponiveis = [
    {'path': 'assets/images/receita_default.png', 'nome': 'Padrão'},
    {'path': 'assets/images/lanche.png', 'nome': 'Lanche'},
    {'path': 'assets/images/salgadinho.png', 'nome': 'Salgadinho'},
    {'path': 'assets/images/torta_salgada.png', 'nome': 'Torta Salgada'},
    {'path': 'assets/images/cachorro_quente.png', 'nome': 'Cachorro Quente'},
    {'path': 'assets/images/prato_de_comida.png', 'nome': 'Prato de Comida'},
    {'path': 'assets/images/salada.png', 'nome': 'Salada'},
    {'path': 'assets/images/bolo.png', 'nome': 'Bolo'},
    {'path': 'assets/images/docinhos.png', 'nome': 'Docinhos'},
    {'path': 'assets/images/torta_doce.png', 'nome': 'Torta Doce'},
    {'path': 'assets/images/mousse.png', 'nome': 'Mousse'},
    {'path': 'assets/images/drinks.png', 'nome': 'Drinks'},
    {'path': 'assets/images/sucos.png', 'nome': 'Sucos'},
  ];

  bool get _isEditMode => widget.recipeId != null;
  
  @override
  void initState() {
    super.initState();
    // Carrega categorias e unidades após o build inicial
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _carregarCategorias();
      await _carregarUnidadesSalvas();
      if (_isEditMode) {
        await _carregarReceitaParaEdicao();
      } else {
        await _recuperarRascunho(); // Traz de volta os passos/ingredientes digitados
      }
      // Em dispositivos com pouca RAM (ex: Moto G), o OS mata o app enquanto a câmera tira foto.
      // Quando o app volta, nós recuperamos a foto tirada e a amarramos de volta.
      _recuperarDeLostData();
    });
  }

  // MÉTODOS DE BLINDAGEM DE DADOS (RASCUNHO)
  bool _rascunhoRecuperado = false;
  // Conta dona desta tela: rascunho e unidades não vão para outra conta (BUG-L33)
  final String? _uid = ReceitaRepository.uidConectado;

  Future<void> _salvarRascunho() async {
    if (_isEditMode) return;
    try {
      final file = await ArquivosDaConta.arquivo(arquivoRascunho, uid: _uid);
      if (file == null) return;
      final dados = {
        'nome': _nomeController.text,
        'categoriaId': _categoriaId,
        'ingredientes': _ingredientes.map((i) => {'nome': i.nome, 'quantidade': i.quantidade, 'unidadeMedida': i.unidadeMedida}).toList(),
        'passos': _passos.map((p) => {'ordem': p.ordem, 'descricao': p.descricao}).toList(),
      };
      // M4: formulário vazio não vira rascunho; se veio de um rascunho
      // recuperado e a pessoa apagou tudo, o rascunho antigo some também.
      // Rascunho mantido pelo "voltar" (P10) não é apagado.
      if (!_rascunhoTemConteudo(dados)) {
        if (_rascunhoRecuperado) await _apagarRascunho();
        return;
      }
      await file.writeAsString(jsonEncode(dados));
    } catch (_) {
      // Rascunho e unidades salvas são best-effort: falha de disco não pode travar o cadastro.
    }
  }

  Future<void> _recuperarRascunho() async {
    try {
      final file = await ArquivosDaConta.arquivo(arquivoRascunho, uid: _uid);
      if (file == null) return;
      if (await file.exists()) {
        final dados = jsonDecode(await file.readAsString());
        if (!_rascunhoTemConteudo(dados)) return;
        // P10: pergunta antes de restaurar. "Descartar" apaga; fechar pelo voltar
        // abre vazio e mantém o rascunho para a próxima vez
        if (!mounted) return;
        final nomeRascunho = (dados as Map)['nome'];
        final continuar = await _perguntarContinuarRascunho(nomeRascunho is String ? nomeRascunho.trim() : '');
        if (continuar == false) {
          await _apagarRascunho();
          return;
        }
        if (continuar != true) return;
        _rascunhoRecuperado = true;
        if (mounted) {
          setState(() {
            if (dados['nome'] != null && _nomeController.text.isEmpty) _nomeController.text = dados['nome'];
            // Id fora do catálogo quebraria o Dropdown (BUG-L03): fica a categoria atual.
            if (dados['categoriaId'] case final int id when Categoria.porId(id) != null) {
              _categoriaId = id;
              _categoriaCampoVersao++;
            }
            if (dados['ingredientes'] != null && _ingredientes.isEmpty) {
              for (var i in dados['ingredientes']) {
                _ingredientes.add(Ingrediente(nome: i['nome'], quantidade: i['quantidade'], unidadeMedida: i['unidadeMedida']));
              }
            }
            if (dados['passos'] != null && _passos.isEmpty) {
              for (var p in dados['passos']) {
                _passos.add(PassoPreparo(ordem: p['ordem'], descricao: p['descricao']));
              }
            }
          });
        }
      }
    } catch (_) {
      // Rascunho e unidades salvas são best-effort: falha de disco não pode travar o cadastro.
    }
  }

  bool _rascunhoTemConteudo(Object? dados) {
    if (dados is! Map) return false;
    final nome = dados['nome'];
    final ingredientes = dados['ingredientes'];
    final passos = dados['passos'];
    return (nome is String && nome.trim().isNotEmpty) ||
        (ingredientes is List && ingredientes.isNotEmpty) ||
        (passos is List && passos.isNotEmpty);
  }

  Future<bool?> _perguntarContinuarRascunho(String nome) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Continuar o rascunho?'),
        content: Text(nome.isEmpty
            ? 'Você começou uma receita e não salvou. Se descartar, o rascunho será apagado.'
            : 'Você começou "$nome" e não salvou. Se descartar, o rascunho será apagado.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Descartar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }

  Future<void> _apagarRascunho() async {
    try {
      final file = await ArquivosDaConta.arquivo(arquivoRascunho, uid: _uid);
      if (file == null) return;
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Rascunho e unidades salvas são best-effort: falha de disco não pode travar o cadastro.
    }
  }

  // Método nativo do package image_picker exclusivo para lidar com 
  // celulares Android que finalizam apps em background: 
  Future<void> _recuperarDeLostData() async {
    final picker = ImagePicker();
    final LostDataResponse response;
    try {
      response = await picker.retrieveLostData();
    } catch (e) {
      // BUG-L30: best-effort, como o rascunho; falha aqui não pode travar o cadastro
      debugPrint('retrieveLostData: ${e.runtimeType}');
      return;
    }
    if (response.isEmpty) {
      return;
    }
    if (response.file != null && mounted) {
      try {
        final saved = await _savePickedFileToAppDir(response.file!.path);
        if (mounted) {
          setState(() {
            _imagemAsset = saved;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _imagemAsset = response.file!.path; // fallback
          });
        }
      }
      // Um pequeno aviso de que a foto foi recuperada após o sistema fechar a memória
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Foto recuperada com sucesso!'),
          backgroundColor: Colors.green.shade600,
          duration: const Duration(seconds: 2),
        ),
      );
    } 
  }

  @override
  void dispose() {
    // Libera recursos do controlador
    _nomeController.dispose();
    super.dispose();
  }
  // Carrega as categorias (catálogo fixo do app)
  Future<void> _carregarCategorias() async {
    if (!mounted) return;
    setState(() {
      _categorias = Categoria.todas;
      final inicial = widget.categoriaInicial;
      if (_categoriaId == null && inicial != null && Categoria.porId(inicial) != null) {
        _categoriaId = inicial;
        _categoriaCampoVersao++;
      }
    });
  }

  // Gerenciamento das Unidades de Medida
  Future<void> _carregarUnidadesSalvas() async {
    try {
      final file = await ArquivosDaConta.arquivo(arquivoUnidades, uid: _uid);
      if (file == null) return;
      if (await file.exists()) {
        final List<dynamic> dados = jsonDecode(await file.readAsString());
        setState(() {
          _unidadesSalvas = dados.map((e) => e.toString()).toSet();
        });
      }
    } catch (_) {
      // Rascunho e unidades salvas são best-effort: falha de disco não pode travar o cadastro.
    }
  }

  Future<void> _carregarReceitaParaEdicao() async {
    if (widget.recipeId == null) return;
    try {
      final receita = await ReceitaRepository.atual.getById(widget.recipeId!);
      if (receita == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Receita não encontrada para edição'),
              backgroundColor: Colors.red.shade600,
            ),
          );
        }
        return;
      }

      if (mounted) {
        setState(() {
          _nomeController.text = receita.titulo;
          if (Categoria.porId(receita.categoriaId) != null) {
            _categoriaId = receita.categoriaId;
            _categoriaCampoVersao++;
          }
          _imagemAsset = receita.imagem;
          _dataCadastroOriginal = receita.dataCadastro;
          _ingredientes
            ..clear()
            ..addAll(receita.ingredientes);
          _passos
            ..clear()
            ..addAll(receita.passos);
        });
      }
    } catch (e) {
      debugPrint('Falha ao carregar receita para edição (${e.runtimeType})');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Não foi possível carregar a receita. Tente de novo.'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  Future<void> _salvarUnidade(String unidade) async {
    final nomeLimpo = unidade.trim();
    if (nomeLimpo.isEmpty) return;
    try {
      setState(() {
        _unidadesSalvas.add(nomeLimpo);
      });
      final file = await ArquivosDaConta.arquivo(arquivoUnidades, uid: _uid);
      if (file == null) return;
      await file.writeAsString(jsonEncode(_unidadesSalvas.toList()));
    } catch (_) {
      // Rascunho e unidades salvas são best-effort: falha de disco não pode travar o cadastro.
    }
  }

  Future<void> _excluirUnidadeSalva(String unidade) async {
    try {
      setState(() {
        _unidadesSalvas.remove(unidade);
      });
      final file = await ArquivosDaConta.arquivo(arquivoUnidades, uid: _uid);
      if (file == null) return;
      await file.writeAsString(jsonEncode(_unidadesSalvas.toList()));
    } catch (_) {
      // Rascunho e unidades salvas são best-effort: falha de disco não pode travar o cadastro.
    }
  }

  void _removerImagem() {
    setState(() {
      _imagemAsset = null;
    });
  }

  Future<void> _tirarFoto() async {
    await _salvarRascunho(); // Salva o processo inteiro escrito até aqui
    try {
      final picker = ImagePicker();
      // Reduzindo as configurações de captura ao MÍNIMO estritamente essencial para impedir 
      // que o SO reinicie o app no Moto G50. Adicionado requestFullMetadata: false 
      // para pular o processamento pesado de EXIF que causa OOM no Android.
      final pickedFile = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70, // Qualidade média/alta que não fica granulada
        maxWidth: 1200, // Tamanho grande o suficiente para não perder pixels na tela
        maxHeight: 1200,
        requestFullMetadata: false, // <-- A grande chave contra o travamento detalhado
      );
      
      if (pickedFile != null && mounted) {
        try {
          final saved = await _savePickedFileToAppDir(pickedFile.path);
          if (mounted) setState(() => _imagemAsset = saved);
        } catch (e) {
          if (mounted) setState(() => _imagemAsset = pickedFile.path);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível tirar a foto. Tente de novo.'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  Future<void> _selecionarGaleria() async {
    await _salvarRascunho(); // Salva prevenção
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70, // Tamanho amigável, qualidade média sem estourar nada
      );
      if (pickedFile != null && mounted) {
        try {
          final saved = await _savePickedFileToAppDir(pickedFile.path);
          if (mounted) setState(() => _imagemAsset = saved);
        } catch (e) {
          if (mounted) setState(() => _imagemAsset = pickedFile.path);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível abrir a galeria. Tente de novo.'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  // Copia o ficheiro selecionado para o diretório de documentos do app e retorna o novo path
  Future<String> _savePickedFileToAppDir(String sourcePath) async {
    final src = File(sourcePath);
    if (!await src.exists()) throw Exception('Arquivo de origem não encontrado');

    // T-285: na pasta da conta, que a exclusão da conta apaga inteira (RN-025)
    var imagesDir = await ArquivosDaConta.pastaDeFotos();
    if (imagesDir == null) {
      final dir = await getApplicationDocumentsDirectory();
      imagesDir = Directory('${dir.path}/receitas_images');
      if (!await imagesDir.exists()) await imagesDir.create(recursive: true);
    }

    final filename = '${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourcePath)}';
    final destPath = '${imagesDir.path}/$filename';
    final dest = await src.copy(destPath);
    return dest.path;
  }

  void _adicionarIngrediente(String nome, double quantidade, String unidade) {
    setState(() {
      _ingredientes.add(
        Ingrediente(
          nome: nome,
          quantidade: quantidade,
          unidadeMedida: unidade,
        ),
      );
    });
  }

  Future<void> _editarIngrediente(int index) async {
    final ingrediente = _ingredientes[index];
    final nomeController = TextEditingController(text: ingrediente.nome);
    final quantidadeController = TextEditingController(
      text: quantidadeParaCampo(ingrediente.quantidade),
    );
    final unidadeController = TextEditingController(
      text: ingrediente.unidadeMedida,
    );
    // A2: Form para mostrar o erro e levar o foco ao campo inválido
    final formKey = GlobalKey<FormState>();
    final nomeFocus = FocusNode();
    final quantidadeFocus = FocusNode();

    await _abrirDialogo(
      descartar: [nomeController, quantidadeController, unidadeController, nomeFocus, quantidadeFocus],
      builder:
          (context) => AlertDialog(
            // Teclado aberto ou fonte grande: rola em vez de cortar campos
            scrollable: true,
            backgroundColor: Colors.white,
            title: const Text(
              'Editar Ingrediente',
              style: TextStyle(color: Colors.black),
            ),
            content: Form(key: formKey, child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nomeController,
                  focusNode: nomeFocus,
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Digite o nome do ingrediente.' : null,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: InputDecoration(
                    labelText: 'Nome do ingrediente',
                    labelStyle: TextStyle(color: Color(0xFF616161)),
                    // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF616161)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.red.shade600),
                    ),
                  ),
                  style: const TextStyle(color: Colors.black),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: quantidadeController,
                  focusNode: quantidadeFocus,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) => erroQuantidade(v ?? ''),
                  decoration: InputDecoration(
                    labelText: 'Quantidade',
                    helperText: 'Deixe em branco para "a gosto".',
                    labelStyle: TextStyle(color: Color(0xFF616161)),
                    // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF616161)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.red.shade600),
                    ),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.black),
                ),
                const SizedBox(height: 8),
                StatefulBuilder(
                  builder: (context, setDialogState) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: unidadeController,
                          decoration: InputDecoration(
                            labelText: 'Unidade (ex: kg, ml, xícaras)',
                            labelStyle: TextStyle(color: Color(0xFF616161)),
                            // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                            enabledBorder: const OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF616161)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: Colors.red.shade600,
                              ),
                            ),
                          ),
                          style: const TextStyle(color: Colors.black),
                        ),
                        if (_unidadesSalvas.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Unidades recentes:',
                            style: TextStyle(fontSize: 12, color: Color(0xFF616161)),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: -8,
                            children:
                                _unidadesSalvas
                                    .map(
                                      (u) => InputChip(
                                        label: Text(
                                          u,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        onPressed: () {
                                          unidadeController.text = u;
                                        },
                                        onDeleted: () async {
                                          await _excluirUnidadeSalva(u);
                                          setDialogState(() {});
                                        },
                                        deleteIcon: const Icon(
                                          Icons.close,
                                          size: 14,
                                        ),
                                      ),
                                    )
                                    .toList(),
                          ),
                        ]
                      ],
                    );
                  },
                ),
              ],
            )),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancelar',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              TextButton(
                onPressed: () {
                  if (!_ingredienteValido(formKey, nomeFocus, quantidadeFocus)) return;
                  final quantidade = lerQuantidade(quantidadeController.text);
                  if (nomeController.text.isNotEmpty && quantidade != null) {
                    _salvarUnidade(unidadeController.text);
                    setState(() {
                      _ingredientes[index] = Ingrediente(
                        nome: nomeController.text,
                        quantidade: quantidade,
                        unidadeMedida: unidadeController.text,
                      );
                    });
                    Navigator.pop(context);
                  }
                },
                child: Text(
                  'Salvar',
                  style: TextStyle(color: Colors.red.shade600),
                ),
              ),
            ],
          ),
    );
  }

  void _removerIngrediente(int index) {
    setState(() {
      _ingredientes.removeAt(index);
    });
  }

  void _adicionarPasso(String descricao) {
    if (descricao.trim().isEmpty) return;
    
    // Separa a descrição por quebras de linha para criar múltiplos passos de uma vez
    final linhas = descricao.split('\n');
    setState(() {
      for (var linha in linhas) {
        final txt = linha.trim();
        if (txt.isNotEmpty) {
          _passos.add(
            PassoPreparo(
              ordem: _passos.length + 1,
              descricao: txt,
            ),
          );
        }
      }
    });
  }

  void _removerPasso(int index) {
    setState(() {
      _passos.removeAt(index);
      for (int i = 0; i < _passos.length; i++) {
        _passos[i] = PassoPreparo(
          ordem: i + 1,
          descricao: _passos[i].descricao,
        );
      }
    });
  }

  Future<void> _abrirImportacaoReceita() async {
    final textoController = TextEditingController();
    await _abrirDialogo(
      descartar: [textoController],
      builder:
          (context) => AlertDialog(
            scrollable: true,
            backgroundColor: Colors.white,
            title: const Text(
              'Importar receita',
              style: TextStyle(color: Colors.black),
            ),
            content: TextField(
              controller: textoController,
              decoration: InputDecoration(
                labelText: 'Cole a receita aqui',
                labelStyle: TextStyle(color: Color(0xFF616161)),
                // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                enabledBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF616161)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.red.shade600),
                ),
              ),
              maxLines: 10,
              style: const TextStyle(color: Colors.black),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  final data = await Clipboard.getData('text/plain');
                  textoController.text = data?.text ?? '';
                },
                child: Text(
                  'Colar',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancelar',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              TextButton(
                onPressed: () {
                  _importarReceitaTexto(textoController.text);
                  Navigator.pop(context);
                },
                child: Text(
                  'Importar',
                  style: TextStyle(color: Colors.red.shade600),
                ),
              ),
            ],
          ),
    );
  }

  void _importarReceitaTexto(String texto) {
    final linhas = texto
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (linhas.isEmpty) return;

    String? titulo;
    String? categoriaNome;
    final ingredientes = <Ingrediente>[];
    final passos = <PassoPreparo>[];

    Ingrediente? parseIngredienteLinha(String linha) {
      var textoItem = linha.trim();
      if (textoItem.startsWith('*')) {
        textoItem = textoItem.substring(1).trim();
      } else if (textoItem.startsWith('-')) {
        textoItem = textoItem.substring(1).trim();
      } else if (textoItem.startsWith('•')) {
        textoItem = textoItem.substring(1).trim();
      }
      if (textoItem.isEmpty) return null;

      final match = RegExp(r'^([0-9]+(?:[.,][0-9]+)?)\s+(.+)$').firstMatch(
        textoItem,
      );
      if (match != null) {
        // Mesma validação da digitação (S-02): número gigante não entra
        final quantidade = lerQuantidade(match.group(1)!);
        if (quantidade == null) {
          return Ingrediente(nome: textoItem, quantidade: 0, unidadeMedida: '');
        }
        // Primeiro " de ", ou unidade composta da lista (P9 iii, P19)
        final partes = separarUnidadeENome(match.group(2)!);
        return Ingrediente(
          nome: partes.nome,
          quantidade: quantidade,
          unidadeMedida: partes.unidade,
        );
      }

      final partes = textoItem.split('|').map((p) => p.trim()).toList();
      // Quantidade inválida ou negativa (P7, P23): não vira 0; a linha entra
      // inteira como nome, como os outros formatos não reconhecidos
      final quantidadeDaLinha = partes.length >= 3 ? lerQuantidade(partes[1]) : null;
      if (quantidadeDaLinha != null) {
        return Ingrediente(
          nome: partes[0],
          quantidade: quantidadeDaLinha,
          unidadeMedida: partes[2],
        );
      }

      return Ingrediente(
        nome: textoItem,
        quantidade: 0,
        unidadeMedida: '',
      );
    }

    String secao = '';
    for (final linha in linhas) {
      final lower = linha.toLowerCase();
      if (lower.startsWith('receita:') ||
          lower.startsWith('titulo:') ||
          lower.startsWith('título:')) {
        final idx = linha.indexOf(':');
        titulo = idx == -1 ? '' : linha.substring(idx + 1).trim();
        continue;
      }
      if (lower.startsWith('categoria:')) {
        final idx = linha.indexOf(':');
        categoriaNome = idx == -1 ? '' : linha.substring(idx + 1).trim();
        continue;
      }
      if (lower.startsWith('ingredientes:')) {
        secao = 'ingredientes';
        continue;
      }
      if (lower.startsWith('modo de preparo:')) {
        secao = 'passos';
        continue;
      }

      if (secao == 'ingredientes') {
        final ingrediente = parseIngredienteLinha(linha);
        if (ingrediente != null) {
          ingredientes.add(ingrediente);
        }
        continue;
      }

      if (secao == 'passos') {
        final textoItem = linha.replaceFirst(RegExp(r'^\d+[\.)]?\s*'), '');
        if (textoItem.isNotEmpty) {
          passos.add(
            PassoPreparo(
              ordem: passos.length + 1,
              descricao: textoItem,
            ),
          );
        }
      }
    }

    // Categoria pelo nome, sem diferenciar maiúsculas nem acentos. Desconhecida
    // (P9 ii): mantém a que estava selecionada e avisa
    int? categoriaId;
    String? avisoCategoria;
    if (categoriaNome != null && categoriaNome.isNotEmpty) {
      final chave = chaveDeTexto(categoriaNome.trim());
      final categoria = Categoria.todas.where((c) => chaveDeTexto(c.nome) == chave).firstOrNull;
      if (categoria != null) {
        categoriaId = categoria.id;
      } else {
        final atual = _categoriaId == null ? null : Categoria.porId(_categoriaId!);
        avisoCategoria = atual == null
            ? 'A categoria "$categoriaNome" não existe no app. Escolha uma categoria antes de salvar.'
            : 'A categoria "$categoriaNome" não existe no app. A receita ficou em ${atual.nome}; troque se quiser.';
      }
    }

    setState(() {
      if (titulo != null && titulo.isNotEmpty) {
        _nomeController.text = titulo;
      }
      if (categoriaId != null) {
        _categoriaId = categoriaId;
        _categoriaCampoVersao++;
      }
      if (ingredientes.isNotEmpty) {
        _ingredientes
          ..clear()
          ..addAll(ingredientes);
      }
      if (passos.isNotEmpty) {
        _passos
          ..clear()
          ..addAll(passos);
      }
      _marcarCategoria = _categoriaId == null;
    });
    // R-06: sem categoria no texto e nenhuma escolhida, avisa (TalkBack lê)
    avisoCategoria ??= _categoriaId == null ? 'Receita importada. Escolha a categoria antes de salvar.' : null;
    if (avisoCategoria != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(avisoCategoria), duration: const Duration(seconds: 6)),
      );
    }
  }

  Future<void> _editarPasso(int index) async {
    final passo = _passos[index];
    final passoController = TextEditingController(text: passo.descricao);
    final formKey = GlobalKey<FormState>();
    final passoFocus = FocusNode();

    await _abrirDialogo(
      descartar: [passoController, passoFocus],
      builder:
          (context) => AlertDialog(
            scrollable: true,
            backgroundColor: Colors.white,
            title: const Text(
              'Editar Passo',
              style: TextStyle(color: Colors.black),
            ),
            content: Form(key: formKey, child: TextFormField(
              controller: passoController,
              focusNode: passoFocus,
              validator: _erroPasso,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: InputDecoration(
                labelText: 'Descrição do passo',
                labelStyle: TextStyle(color: Color(0xFF616161)),
                // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                enabledBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF616161)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.red.shade600),
                ),
              ),
              maxLines: 3,
              style: const TextStyle(color: Colors.black),
            )),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancelar',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              TextButton(
                onPressed: () {
                  // Foco no campo: o TalkBack lê o rótulo e o erro (A2, como no ingrediente)
                  if (!(formKey.currentState?.validate() ?? false)) {
                    passoFocus.requestFocus();
                    return;
                  }
                  setState(() {
                    _passos[index] = PassoPreparo(
                      ordem: passo.ordem,
                      descricao: passoController.text.trim(),
                    );
                  });
                  Navigator.pop(context);
                },
                child: Text(
                  'Salvar',
                  style: TextStyle(color: Colors.red.shade600),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _salvarReceita() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ingredientes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Adicione pelo menos um ingrediente'),
          backgroundColor: Colors.red.shade600,
        ),
      );
      return;
    }
    if (_passos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Adicione pelo menos um passo de preparo'),
          backgroundColor: Colors.red.shade600,
        ),
      );
      return;
    }
    _formKey.currentState!.save();
    final nome = _nomeController.text.trim();
    try {
      final receita = Receita(
        id: _isEditMode ? widget.recipeId : null,
        titulo: nome,
        descricao: 'Receita de ${nome.toLowerCase()}',
        tempoPreparo: 0,
        porcoes: 0,
        dificuldade: 0,
        dataCadastro: _isEditMode
            ? (_dataCadastroOriginal ?? DateTime.now())
            : DateTime.now(),
        categoriaId: _categoriaId!,
        imagem: _imagemAsset,
        ingredientes: List.of(_ingredientes),
        passos: List.of(_passos),
      );

      // Uma gravação com a receita inteira: fica no aparelho na hora e
      // vai para a nuvem quando houver conexão
      ReceitaRepository.atual.save(receita);

      // Só a receita nova limpa o rascunho; salvar uma edição não apaga o
      // rascunho de uma receita nova guardado (A1, RN-017)
      if (!_isEditMode) await _apagarRascunho();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Receita atualizada com sucesso!'
                  : 'Receita salva com sucesso!',
            ),
            backgroundColor: Colors.green.shade600,
          ),
        );
        Navigator.pop(context, true);
      }
    } on ReceitaInvalida catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.mensagem),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    } catch (e) {
      debugPrint('Falha ao salvar receita (${e.runtimeType})');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Não foi possível salvar a receita. Tente de novo.'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  // Abre um diálogo sem foco em campo da tela: ao fechar, o Flutter devolveria o foco ao último
  // campo (o nome), reabrindo o teclado e rolando a página até o topo (B-001)
  // Fecha só pelos botões (Cancelar/Salvar): toque fora ou "voltar" do Android
  // apagavam o que foi digitado
  // A2: valida o diálogo de ingrediente; com erro, leva o foco ao primeiro
  // campo inválido (o TalkBack lê rótulo e erro)
  bool _ingredienteValido(GlobalKey<FormState> key, FocusNode nome, FocusNode quantidade) {
    final form = key.currentState;
    if (form == null || form.validate()) return true;
    final invalidos = form.validateGranularly();
    final nomeInvalido = invalidos.any((c) => c.errorText == 'Digite o nome do ingrediente.');
    (nomeInvalido ? nome : quantidade).requestFocus();
    return false;
  }

  /// Abre um diálogo que só fecha pelos botões (T-236). [descartar] recebe os
  /// controllers e focus nodes do diálogo: são liberados quando a animação de
  /// saída termina (`route.completed`), não no pop, que ainda redesenha os
  /// campos (T-238).
  Future<T?> _abrirDialogo<T>({
    required WidgetBuilder builder,
    List<ChangeNotifier> descartar = const [],
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<T>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (context) => PopScope(canPop: false, child: builder(context)),
    );
    route.completed.then((_) {
      for (final item in descartar) {
        item.dispose();
      }
    });
    return navigator.push(route);
  }

  /// Validação do campo de passo (T-238): vazio ou só espaços avisa na hora.
  static String? _erroPasso(String? valor) =>
      (valor ?? '').trim().isEmpty ? 'Digite a descrição do passo.' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppbarCustomizado(
        titulo: _isEditMode ? "Editar Receita" : "Cadastro",
        mostrarIconeAdicionar: false,
      ),
      backgroundColor: Colors.grey.shade50,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: DropdownButtonFormField<int>(
                  // initialValue só vale na criação: a key recria o campo quando a categoria muda por código (rascunho, edição).
                  key: ValueKey(_categoriaCampoVersao),
                  initialValue: _categoriaId,
                  items:
                      _categorias
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.nome),
                            ),
                          )
                          .toList(),
                  onChanged: (v) => setState(() => _categoriaId = v),
                  decoration: InputDecoration(
                    labelText: 'Categoria',
                    hintText: 'Selecione uma categoria',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator:
                      (v) => v == null ? 'Escolha a categoria da receita.' : null,
                  forceErrorText:
                      _marcarCategoria && _categoriaId == null ? 'Escolha a categoria da receita.' : null,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nomeController,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(tituloMaxLength),
                ],
                decoration: InputDecoration(
                  hintText: 'Digite o nome da receita',
                  prefixIcon: const Icon(Icons.restaurant),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator:
                    (v) => v?.isEmpty == true ? 'Nome é obrigatório' : null,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _abrirImportacaoReceita,
                icon: const Icon(Icons.content_paste),
                label: const Text('Importar receita'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey.shade200,
                  foregroundColor: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.red.shade300),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Imagem da Receita',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                        if (_imagemAsset != null)
                          IconButton(
                            onPressed: _removerImagem,
                            icon: const Icon(Icons.delete),
                            color: Colors.red.shade600,
                            tooltip: 'Remover imagem',
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_imagemAsset != null)
                      Container(
                        height: 250,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.white,
                          border: Border.all(
                            color: Colors.red.shade600,
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _imagemAsset!.startsWith('assets/')
                              ? Image.asset(
                                  _imagemAsset!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.restaurant,
                                          size: 80,
                                          color: Colors.red.shade600,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _imagensDisponiveis.firstWhere(
                                            (img) => img['path'] == _imagemAsset,
                                            orElse: () => {'nome': 'Imagem Selecionada'},
                                          )['nome']!,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                )
                              : Image.file(
                                  File(_imagemAsset!),
                                  fit: BoxFit.cover,
                                  cacheWidth: 800, // Ajuste para renderizar bem dimensionado
                                  filterQuality: FilterQuality.medium, // Melhora a granulação
                                  errorBuilder: (context, error, stackTrace) {
                                    return Center(
                                      child: Icon(
                                        Icons.restaurant,
                                        size: 80,
                                        color: Colors.red.shade600,
                                      ),
                                    );
                                  },
                                ),
                        ),
                      )
                    else
                      Container(
                        height: 250,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt,
                              size: 48,
                              color: Colors.red.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Nenhuma imagem selecionada',
                              style: TextStyle(color: const Color(0xFF616161)),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _selecionarGaleria,
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Galeria'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _tirarFoto,
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Tirar Foto'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ingredientes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_ingredientes.isEmpty)
                      Text(
                        'Nenhum ingrediente adicionado',
                        style: TextStyle(color: Colors.grey.shade600),
                      )
                    else
                      ..._ingredientes.asMap().entries.map((entry) {
                        final index = entry.key;
                        final ingrediente = entry.value;
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '• ${textoDoIngrediente(nome: ingrediente.nome, quantidade: ingrediente.quantidade, unidade: ingrediente.unidadeMedida)}',
                                  style: const TextStyle(color: Colors.black),
                                ),
                              ),
                              IconButton(
                                onPressed: () => _editarIngrediente(index),
                                icon: const Icon(Icons.edit),
                                color: Colors.orange.shade700,
                                iconSize: 20,
                              ),
                              IconButton(
                                onPressed: () => _removerIngrediente(index),
                                icon: const Icon(Icons.delete),
                                color: Colors.red.shade600,
                                iconSize: 20,
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final nomeController = TextEditingController();
                        final quantidadeController = TextEditingController();
                        final unidadeController = TextEditingController();
                        // A2: Form para mostrar o erro e levar o foco ao campo inválido
                        final formKey = GlobalKey<FormState>();
                        final nomeFocus = FocusNode();
                        final quantidadeFocus = FocusNode();
                        await _abrirDialogo(
                          descartar: [nomeController, quantidadeController, unidadeController, nomeFocus, quantidadeFocus],
                          builder:
                              (context) => AlertDialog(
                                scrollable: true,
                                backgroundColor: Colors.white,
                                title: const Text(
                                  'Adicionar Ingrediente',
                                  style: TextStyle(color: Colors.black),
                                ),
                                content: Form(key: formKey, child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextFormField(
                                      controller: nomeController,
                                      focusNode: nomeFocus,
                                      autofocus: true,
                                      validator: (v) => (v ?? '').trim().isEmpty ? 'Digite o nome do ingrediente.' : null,
                                      autovalidateMode: AutovalidateMode.onUserInteraction,
                                      decoration: InputDecoration(
                                        labelText: 'Nome do ingrediente',
                                        labelStyle: TextStyle(
                                          color: Colors.grey.shade700,
                                        ),
                                        // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                                        enabledBorder: const OutlineInputBorder(
                                          borderSide: BorderSide(color: Color(0xFF616161)),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderSide: BorderSide(
                                            color: Colors.red.shade600,
                                          ),
                                        ),
                                      ),
                                      style: const TextStyle(
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: quantidadeController,
                                      focusNode: quantidadeFocus,
                                      autovalidateMode: AutovalidateMode.onUserInteraction,
                                      validator: (v) => erroQuantidade(v ?? ''),
                                      decoration: InputDecoration(
                                        labelText: 'Quantidade',
                                        helperText: 'Deixe em branco para "a gosto".',
                                        labelStyle: TextStyle(
                                          color: Colors.grey.shade700,
                                        ),
                                        // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                                        enabledBorder: const OutlineInputBorder(
                                          borderSide: BorderSide(color: Color(0xFF616161)),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderSide: BorderSide(
                                            color: Colors.red.shade600,
                                          ),
                                        ),
                                      ),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      style: const TextStyle(
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    StatefulBuilder(
                                      builder: (context, setDialogState) {
                                        return Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            TextField(
                                              controller: unidadeController,
                                              decoration: InputDecoration(
                                                labelText: 'Unidade (ex: kg, ml, xícaras)',
                                                labelStyle: TextStyle(
                                                  color: Colors.grey.shade700,
                                                ),
                                                // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                                                enabledBorder: const OutlineInputBorder(
                                                  borderSide: BorderSide(color: Color(0xFF616161)),
                                                ),
                                                focusedBorder: OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: Colors.red.shade600,
                                                  ),
                                                ),
                                              ),
                                              style: const TextStyle(
                                                color: Colors.black,
                                              ),
                                            ),
                                            if (_unidadesSalvas.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              const Text('Unidades recentes:', style: TextStyle(fontSize: 12, color: Color(0xFF616161))),
                                              const SizedBox(height: 4),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: -8,
                                                children: _unidadesSalvas.map((u) => InputChip(
                                                  label: Text(u, style: const TextStyle(fontSize: 12)),
                                                  onPressed: () {
                                                    unidadeController.text = u;
                                                  },
                                                  onDeleted: () async {
                                                    await _excluirUnidadeSalva(u);
                                                    setDialogState(() {}); // Atualiza UI do Dialog
                                                  },
                                                  deleteIcon: const Icon(Icons.close, size: 14),
                                                )).toList(),
                                              ),
                                            ]
                                          ],
                                        );
                                      }
                                    ),
                                  ],
                                )),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      'Cancelar',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      if (!_ingredienteValido(formKey, nomeFocus, quantidadeFocus)) return;
                                      final quantidade = lerQuantidade(quantidadeController.text);
                                      if (nomeController.text.isNotEmpty && quantidade != null) {
                                        _salvarUnidade(unidadeController.text);
                                        _adicionarIngrediente(
                                          nomeController.text,
                                          quantidade,
                                          unidadeController.text,
                                        );
                                        Navigator.pop(context);
                                      }
                                    },
                                    child: Text(
                                      'Adicionar',
                                      style: TextStyle(
                                        color: Colors.red.shade600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar Ingrediente'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Modo de Preparo',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_passos.isEmpty)
                      Text(
                        'Nenhum passo adicionado',
                        style: TextStyle(color: const Color(0xFF616161)),
                      )
                    else
                      ..._passos.asMap().entries.map((entry) {
                        final index = entry.key;
                        final passo = entry.value;
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  '${passo.ordem}. ${passo.descricao}',
                                  style: const TextStyle(color: Colors.black),
                                ),
                              ),
                              IconButton(
                                onPressed: () => _editarPasso(index),
                                icon: const Icon(Icons.edit),
                                color: Colors.orange.shade700,
                                iconSize: 20,
                              ),
                              IconButton(
                                onPressed: () => _removerPasso(index),
                                icon: const Icon(Icons.delete),
                                color: Colors.red.shade600,
                                iconSize: 20,
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final passoController = TextEditingController();
                        final formKey = GlobalKey<FormState>();
                        final passoFocus = FocusNode();
                        await _abrirDialogo(
                          descartar: [passoController, passoFocus],
                          builder:
                              (context) => AlertDialog(
                                scrollable: true,
                                backgroundColor: Colors.white,
                                title: const Text(
                                  'Adicionar Passo',
                                  style: TextStyle(color: Colors.black),
                                ),
                                content: Form(key: formKey, child: TextFormField(
                                  controller: passoController,
                                  focusNode: passoFocus,
                                  autofocus: true,
                                  validator: _erroPasso,
                                  autovalidateMode: AutovalidateMode.onUserInteraction,
                                  decoration: InputDecoration(
                                    labelText: 'Descrição do passo',
                                    labelStyle: TextStyle(
                                      color: Colors.grey.shade700,
                                    ),
                                    // T-321: cinza no normal (contraste ≥ 3:1); vermelho no foco, padrão no erro
                                    enabledBorder: const OutlineInputBorder(
                                      borderSide: BorderSide(color: Color(0xFF616161)),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.red.shade600,
                                      ),
                                    ),
                                  ),
                                  maxLines: 3,
                                  style: const TextStyle(color: Colors.black),
                                )),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      'Cancelar',
                                      style: TextStyle(
                                        color: const Color(0xFF616161),
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      if (!(formKey.currentState?.validate() ?? false)) {
                                        passoFocus.requestFocus();
                                        return;
                                      }
                                      _adicionarPasso(passoController.text);
                                      Navigator.pop(context);
                                    },
                                    child: Text(
                                      'Adicionar',
                                      style: TextStyle(
                                        color: Colors.red.shade600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar Passo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _salvarReceita,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  _isEditMode ? 'Salvar Alterações' : 'Salvar Receita',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
