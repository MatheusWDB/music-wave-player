import 'package:flutter/material.dart';

/// Esqueleto das telas de detalhe (artista, álbum, playlist): AppBar com
/// ações, cabeçalho, divisor e lista com estado vazio.
///
/// Na vertical o cabeçalho fica fixo acima da lista. Na horizontal ele rola
/// junto com a lista, que passa a usar a tela toda (a altura útil é pequena
/// demais pra cabeçalho + estatísticas fixos).
class DetailListScaffold extends StatelessWidget {
  final String title;
  final List<Widget> actions;

  /// Tudo que fica acima da lista (capa, textos, estatísticas), sem divisor.
  final Widget header;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget emptyState;
  final bool loading;
  final Widget? floatingActionButton;

  /// Barra fixa na base da tela (ex.: ações da seleção).
  final Widget? bottomBar;

  const DetailListScaffold({
    super.key,
    required this.title,
    required this.header,
    required this.itemCount,
    required this.itemBuilder,
    required this.emptyState,
    this.actions = const [],
    this.loading = false,
    this.floatingActionButton,
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomBar,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          // Só as laterais: o ListView já aplica o inset inferior sozinho.
          : SafeArea(
              top: false,
              bottom: false,
              child: landscape ? _buildLandscape(context) : _buildPortrait(),
            ),
    );
  }

  Widget _buildPortrait() {
    return Column(
      children: [
        header,
        const Divider(height: 1),
        Expanded(
          child: itemCount == 0
              ? emptyState
              : ListView.builder(
                  itemCount: itemCount,
                  itemBuilder: itemBuilder,
                ),
        ),
      ],
    );
  }

  Widget _buildLandscape(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(children: [header, const Divider(height: 1)]),
        ),
        if (itemCount == 0)
          SliverFillRemaining(hasScrollBody: false, child: emptyState)
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              itemBuilder,
              childCount: itemCount,
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: bottomInset)),
      ],
    );
  }
}
