import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/data/firebase_setup.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/widgets/appbar_customizado.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';
import 'package:livro_de_receita/pages/cadastro_page.dart';
import 'package:livro_de_receita/pages/categoria_page.dart';
import 'package:livro_de_receita/pages/excluir_conta_page.dart';
import 'package:livro_de_receita/pages/recipe_details_page.dart';
import 'package:livro_de_receita/widgets/recipe_image_widget.dart';
import 'package:livro_de_receita/models/receita.dart';

void main() async {
  // Garante que o Flutter seja inicializado antes de usar plugins
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase: login e banco de receitas (local no aparelho + nuvem)
  await initFirebase();

  runApp(MainApp(auth: FirebaseAuthService(FirebaseAuth.instance)));
}

// Mensagens que aparecem por cima de qualquer tela
final GlobalKey<ScaffoldMessengerState> _messengerKey =
    GlobalKey<ScaffoldMessengerState>();

// Conecta as receitas do usuário autenticado
Future<void> _conectarUsuarioFirebase(String uid) async {
  final repo = ReceitaRepository(
    firestore: FirebaseFirestore.instance,
    uid: uid,
  );
  ReceitaRepository.conectar(repo);
  await ArquivosDaConta.adotarArquivosAntigos(uid);
}

// RN-025 / P24: a conta foi excluída em outro aparelho (ou por pedido de e-mail)
Future<void> _limparContaExcluidaFirebase(AuthService auth, String uid) {
  final firestore = FirebaseFirestore.instance;
  return LimpezaDeContaExcluida(
    auth: auth,
    repositorio: ReceitaRepository(firestore: firestore, uid: uid),
    apagarBancoLocal: () => ReceitaRepository.apagarBancoLocal(firestore),
  ).limpar();
}

// T-389 (DONO 2026-12-22): conta excluída com outra já conectada → só o que é da excluída
// (pasta da conta e fotos dela); o banco local e os arquivos antigos da raiz ficam
Future<void> _apagarPastaDaContaExcluida(String uid) => limparPastaDeContaExcluida(
  ReceitaRepository(firestore: FirebaseFirestore.instance, uid: uid),
);

class MainApp extends StatelessWidget {
  const MainApp({
    super.key,
    required this.auth,
    this.conectarUsuario = _conectarUsuarioFirebase,
    this.limparContaExcluida = _limparContaExcluidaFirebase,
  });

  final AuthService auth;
  final Future<void> Function(String uid) conectarUsuario;
  final Future<void> Function(AuthService auth, String uid) limparContaExcluida;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Livro de Receitas',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      initialRoute: '/',
      routes: {
        '/':
            (context) => AuthGate(
              auth: auth,
              onSignedIn: conectarUsuario,
              onSignedOut: ReceitaRepository.desconectar,
              aoContaExcluida: (uid) => limparContaExcluida(auth, uid),
              aoContaExcluidaComOutraConectada: _apagarPastaDaContaExcluida,
              home: LivroDeReceitas(auth: auth),
            ),
        '/cadastro': (context) => const Cadastro(),
      },
      // Configuração do tema global do app
      theme: ThemeData(
        // T-335 / R-05: sem colorScheme o M3 herdava roxo (cursor, alças de
        // seleção, TextButton sem estilo, fundo de diálogo)
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE53935)).copyWith(
          primary: const Color(0xFFD32F2F),
          error: const Color(0xFFB3261E),
        ),
        scaffoldBackgroundColor: Colors.grey.shade50,
        dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
        // R-12: cards e menus seguem brancos (a semente vermelha os deixaria rosados)
        cardTheme: const CardThemeData(color: Colors.white),
        popupMenuTheme: const PopupMenuThemeData(color: Colors.white),
        // Tema da AppBar
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.red.shade600,
          foregroundColor: Colors.white,
          centerTitle: true,
          titleTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        // Tema dos botões elevados
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade600,
            foregroundColor: Colors.white,
          ),
        ),
        // Tema dos campos de entrada
        // T-321 / R-03: canto de 8dp como os campos do cadastro e do login;
        // contorno cinza #616161 (≥ 3:1), vermelho no foco
        // T-335 / R-04: rótulo cinza; no foco red.shade700 (5,0:1, texto
        // pequeno); no erro a cor de erro. Os diálogos não repetem mais isso
        inputDecorationTheme: InputDecorationTheme(
          // R-13: rótulo em repouso também fica com a cor de erro no erro
          labelStyle: WidgetStateTextStyle.resolveWith(
            (s) => TextStyle(color: s.contains(WidgetState.error) ? const Color(0xFFB3261E) : const Color(0xFF616161)),
          ),
          floatingLabelStyle: WidgetStateTextStyle.resolveWith(
            (s) => TextStyle(
              color: s.contains(WidgetState.error)
                  ? const Color(0xFFB3261E)
                  : s.contains(WidgetState.focused)
                      ? const Color(0xFFD32F2F)
                      : const Color(0xFF616161),
            ),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF616161)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            // R-11: mesmo token do rótulo em foco (#D32F2F)
            borderSide: const BorderSide(color: Color(0xFFD32F2F), width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF616161)),
          ),
        ),
        // Tema do botão flutuante
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: Colors.red.shade600,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }
}

// Tela principal do livro de receitas (com estado)
class LivroDeReceitas extends StatefulWidget {
  const LivroDeReceitas({super.key, this.auth});

  // Conta conectada (menu com o e-mail e a opção de sair)
  final AuthService? auth;

  @override
  State<StatefulWidget> createState() => _LivroDeReceitas();
}

// Estado da tela principal
class _LivroDeReceitas extends State<LivroDeReceitas> {
  List<Receita> _salgados = [];
  List<Receita> _doces = [];
  List<Receita> _bebidas = [];

  // Indica se está carregando dados
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarReceitas();
  }

  Future<void> _carregarReceitas() async {
    try {
      // Mostra indicador de carregamento
      setState(() {
        _isLoading = true;
      });

      final receitas = await ReceitaRepository.atual.getAll();
      if (!mounted) return;

      setState(() {
        _salgados = receitas.where((r) => r.categoriaId == 1).toList();
        _doces = receitas.where((r) => r.categoriaId == 2).toList();
        _bebidas = receitas.where((r) => r.categoriaId == 3).toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Falha ao carregar receitas (${e.runtimeType})');
      if (!mounted) return;
      // Para carregamento em caso de erro
      setState(() {
        _isLoading = false;
      });

      // Exibe mensagem de erro
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível carregar as receitas. Puxe a tela para tentar de novo.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // RN-025: tela de exclusão de conta
  void _abrirExcluirConta() {
    final auth = widget.auth;
    if (auth == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExcluirContaPage(
          exclusao: ExclusaoDeConta(auth: auth, repositorio: ReceitaRepository.atual),
        ),
      ),
    );
  }

  // Sai da conta; avisa se ainda há alterações que não chegaram à nuvem
  Future<void> _sair() async {
    final auth = widget.auth;
    if (auth == null) return;
    final enviado = await ReceitaRepository.atual.waitForPendingWrites();
    if (!enviado && mounted) {
      final sairMesmoAssim = await showDialog<bool>(
        context: context,
        barrierDismissible: false, // RN-028: toque fora não fecha
        builder:
            (context) => AlertDialog(
              title: const Text('Alterações ainda não enviadas'),
              content: const Text(
                'Algumas alterações ainda não chegaram à nuvem (sem internet?). '
                'Se sair agora, elas podem não ser enviadas. '
                'Conecte-se à internet e tente sair de novo.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(
                    'Sair mesmo assim',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
            ),
      );
      if (sairMesmoAssim != true) return;
    }
    await auth.signOut();
  }

  void _navegarParaDetalhesReceita(BuildContext context, Receita recipe) async {
    // Obtém referência do Navigator para uso seguro
    final navigator = Navigator.of(context);

    try {
      if (recipe.id == null) {
        throw Exception('ID da receita é nulo');
      }

      // Verifica se a tela ainda está ativa
      if (!mounted) return;

      // Define imagem da receita ou usa padrão
      String imageUrl = recipe.imagem ?? 'assets/images/receita_default.png';

      // Cria a página de detalhes
      final detailsPage = RecipeDetailsPage(
        title: recipe.titulo,
        imageUrl: imageUrl,
        ingredients: [], // Será carregado na tela de detalhes
        instructions: [], // Será carregado na tela de detalhes
        recipeId: recipe.id,
      );

      // Verifica novamente se a tela está ativa antes de navegar
      if (!mounted) return;

      final result = await navigator.push(
        MaterialPageRoute(builder: (context) => detailsPage),
      );

      // Verifica se ainda está ativa após navegação
      if (!mounted) return;

      // Se receita foi modificada/excluída, recarrega lista
      if (result == true) {
        _carregarReceitas();
      }
    } catch (e) {
      if (!mounted) return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppbarCustomizado(
        aoCriarReceita: _carregarReceitas,
        emailUsuario: widget.auth?.currentEmail,
        aoSair: widget.auth == null ? null : _sair,
        aoExcluirConta: widget.auth == null ? null : _abrirExcluirConta,
      ),
      body:
          // Estado 1: Carregando dados
          _isLoading
              ? Center(
                // Indicador de carregamento circular
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Colors.red.shade600,
                  ),
                ),
              )
              // Estado 2: Exibindo receitas por categoria
              : RefreshIndicator(
                // Permite atualizar puxando para baixo
                onRefresh: _carregarReceitas,
                // Scroll principal da tela
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Seção de Salgados
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => const CategoriaPage(
                                          categoriaId: 1,
                                          titulo: 'Salgados',
                                          icone: Icons.restaurant,
                                        ),
                                  ),
                                ),
                            child: _buildSectionTitle('Salgados'),
                          ),
                          // Botão "Ver Todos" para salgados
                          ElevatedButton.icon(
                            onPressed:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => const CategoriaPage(
                                          categoriaId: 1,
                                          titulo: 'Salgados',
                                          icone: Icons.restaurant,
                                        ),
                                  ),
                                ),
                            icon: const Icon(Icons.restaurant, size: 18),
                            label: const Text('Ver Todos'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Cards de receitas salgadas
                      _buildRecipeCards(_salgados),
                      const SizedBox(height: 24),

                      // Seção de Doces
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => const CategoriaPage(
                                          categoriaId: 2,
                                          titulo: 'Doces',
                                          icone: Icons.cake,
                                        ),
                                  ),
                                ),
                            child: _buildSectionTitle('Doces'),
                          ),
                          // Botão "Ver Todos" para doces
                          ElevatedButton.icon(
                            onPressed:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => const CategoriaPage(
                                          categoriaId: 2,
                                          titulo: 'Doces',
                                          icone: Icons.cake,
                                        ),
                                  ),
                                ),
                            icon: const Icon(Icons.cake, size: 18),
                            label: const Text('Ver Todos'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Cards de receitas doces
                      _buildRecipeCards(_doces),
                      const SizedBox(height: 24),

                      // Seção de Bebidas
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Título clicável da seção
                          InkWell(
                            onTap:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => const CategoriaPage(
                                          categoriaId: 3,
                                          titulo: 'Bebidas',
                                          icone: Icons.local_drink,
                                        ),
                                  ),
                                ),
                            child: _buildSectionTitle('Bebidas'),
                          ),
                          // Botão "Ver Todos" para bebidas
                          ElevatedButton.icon(
                            onPressed:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => const CategoriaPage(
                                          categoriaId: 3,
                                          titulo: 'Bebidas',
                                          icone: Icons.local_drink,
                                        ),
                                  ),
                                ),
                            icon: const Icon(Icons.local_drink, size: 18),
                            label: const Text('Ver Todos'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Cards de bebidas
                      _buildRecipeCards(_bebidas),
                    ],
                  ),
                ),
              ),
    );
  }

  // Constrói o widget de título de seção estilizado
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  // Constrói a lista horizontal de cards de receitas
  Widget _buildRecipeCards(List<Receita> recipes) {
    // Se não há receitas, exibe mensagem
    if (recipes.isEmpty) {
      return SizedBox(
        height: 260,
        child: Center(
          child: Text(
            'Nenhuma receita cadastrada',
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
          ),
        ),
      );
    }

    // Lista horizontal de receitas
    return SizedBox(
      height: 260, // Altura fixa para scroll horizontal
      child: ListView.builder(
        scrollDirection: Axis.horizontal, // Scroll horizontal
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        itemCount: recipes.length,
        itemBuilder: (context, index) {
          final recipe = recipes[index];
          // Container com margem para cada card
          return Container(
            margin: const EdgeInsets.only(right: 16.0),
            // Card clicável
            child: InkWell(
              onTap: () => _navegarParaDetalhesReceita(context, recipe),
              borderRadius: BorderRadius.circular(12),
              // Tamanho fixo do card
              child: SizedBox(
                width: 220,
                // Coluna com imagem e título
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Imagem da receita com bordas arredondadas
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: RecipeImageWidget(
                        imagePath: recipe.imagem,
                        width: double.infinity,
                        height: 180,
                        borderRadius: BorderRadius.circular(12),
                        fallbackIcon: _getIconForCategory(recipe),
                        fallbackIconSize: 64,
                      ),
                    ),
                    // Espaçamento
                    const SizedBox(height: 8),
                    // Título da receita
                    Text(
                      recipe.titulo,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2, // Máximo 2 linhas
                      overflow:
                          TextOverflow.ellipsis, // Reticências se muito longo
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Retorna o ícone apropriado baseado na categoria da receita
  IconData _getIconForCategory(Receita recipe) {
    switch (recipe.categoriaId) {
      case 1: // Salgados
        return Icons.restaurant;
      case 2: // Doces
        return Icons.cake;
      case 3: // Bebidas
        return Icons.local_drink;
      default: // Padrão
        return Icons.restaurant;
    }
  }
}
