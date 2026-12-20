import 'package:flutter/material.dart';
import 'package:livro_de_receita/pages/cadastro_page.dart';
import 'package:livro_de_receita/util/links.dart';

class AppbarCustomizado extends StatelessWidget implements PreferredSizeWidget {
  final String? titulo;
  final bool mostrarIconeAdicionar;
  // Recarrega a tela de origem depois que uma receita nova é salva
  final VoidCallback? aoCriarReceita;
  // Menu da conta (só na tela inicial): e-mail conectado e opção de sair
  final String? emailUsuario;
  final VoidCallback? aoSair;
  // RN-025: abre a tela de exclusão de conta (mesma condição de aoSair)
  final VoidCallback? aoExcluirConta;

  // Construtor
  const AppbarCustomizado({
    super.key,
    this.titulo,
    this.mostrarIconeAdicionar = true,
    this.aoCriarReceita,
    this.emailUsuario,
    this.aoSair,
    this.aoExcluirConta,
  });

  @override
  Widget build(BuildContext context) {
    // Verifica se é possível voltar à tela anterior
    final bool canPop = Navigator.canPop(context);

    return AppBar(
      leading: canPop
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pop(context);
              },
            )
          : null, // Não mostra botão se não houver tela anterior

      // Define se usa título personalizado ou padrão
      title: Text(
        titulo ?? "Livro de Receitas",
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      centerTitle: true,
      // Define ações do lado direito da barra
      actions: [
        if (mostrarIconeAdicionar)
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Nova receita',
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const Cadastro()),
              );
              if (result == true) {
                if (aoCriarReceita != null) {
                  aoCriarReceita!();
                } else if (context.mounted) {
                  // Sem callback, recarrega a rota inicial do livro de receitas
                  Navigator.pushReplacementNamed(context, '/');
                }
              }
            },
          ),
        if (aoSair != null)
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle),
            tooltip: 'Conta',
            onSelected: (opcao) {
              if (opcao == 'sair') aoSair!();
              if (opcao == 'excluir') aoExcluirConta?.call();
              // J-04: depois que o menu fecha, pelo ScaffoldMessenger da página
              if (opcao == 'privacidade') LinksDoApp.abrirPolitica(context);
            },
            itemBuilder: (context) => [
              if (emailUsuario != null)
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(
                    emailUsuario!,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              const PopupMenuItem<String>(
                value: 'sair',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20),
                    SizedBox(width: 8),
                    Flexible(child: Text('Sair')),
                  ],
                ),
              ),
              if (LinksDoApp.temPolitica)
                PopupMenuItem<String>(
                  value: 'privacidade',
                  child: Semantics(
                    link: true,
                    label: 'Política de Privacidade, abre no navegador',
                    excludeSemantics: true,
                    child: const Row(
                      children: [
                        Icon(Icons.privacy_tip_outlined, size: 20),
                        SizedBox(width: 8),
                        Flexible(child: Text('Política de Privacidade')),
                        SizedBox(width: 4),
                        Icon(Icons.open_in_new, size: 16),
                      ],
                    ),
                  ),
                ),
              if (aoExcluirConta != null) ...[
                const PopupMenuDivider(),
                PopupMenuItem<String>(
                  value: 'excluir',
                  child: Row(
                    children: [
                      Icon(Icons.delete_forever, size: 20, color: Theme.of(context).colorScheme.error),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text('Excluir conta', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }

  // Define a altura preferida da AppBar (padrão do Flutter)
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
