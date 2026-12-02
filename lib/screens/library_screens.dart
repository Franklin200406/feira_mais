import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/store.dart';
import '../providers/library_provider.dart';
import '../providers/product_provider.dart';
import '../providers/store_provider.dart';
import '../widgets/product_grid.dart';
import '../widgets/state_views.dart';
import '../widgets/store_avatar.dart';
import 'store_screen.dart';

/// Barra superior padrão das telas do menu "Mais".
PreferredSizeWidget _appBar(String title, {List<Widget>? actions}) => AppBar(
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      actions: actions,
    );

/// Corpo comum: carregando, erro, vazio ou o conteúdo.
Widget _body({
  required bool loading,
  required String? error,
  required bool isEmpty,
  required VoidCallback onRetry,
  required Widget empty,
  required Widget Function() content,
}) {
  if (loading) return const Center(child: CircularProgressIndicator());
  if (error != null && isEmpty) {
    return ErrorView(message: error, onRetry: onRetry);
  }
  if (isEmpty) return Center(child: SingleChildScrollView(child: empty));
  return content();
}

List<Product> _resolve(ProductProvider products, List<String> ids) => [
      for (final id in ids)
        ?products.byId(id),
    ];

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final products = context.watch<ProductProvider>();
    final list = _resolve(products, library.favoriteIds);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _appBar('Favoritos'),
      body: _body(
        loading: library.loading || (products.loading && products.all.isEmpty),
        error: library.error ?? products.error,
        isEmpty: list.isEmpty,
        onRetry: products.refresh,
        empty: const EmptyView(
          icon: Icons.favorite_border,
          title: 'Nenhum favorito ainda',
          hint: 'Toque no coração na página de um produto para salvá-lo aqui.',
        ),
        content: () => ListView(
          padding: const EdgeInsets.all(16),
          children: [ProductGrid(products: list)],
        ),
      ),
    );
  }
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar histórico'),
        content: const Text('Remover todos os produtos vistos recentemente?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final done = await library.clearHistory();
    messenger.showSnackBar(SnackBar(
      content: Text(done
          ? 'Histórico apagado.'
          : (library.error ?? 'Não foi possível limpar o histórico.')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final products = context.watch<ProductProvider>();
    final list = _resolve(products, library.historyIds);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _appBar('Histórico', actions: [
        if (list.isNotEmpty)
          IconButton(
            tooltip: 'Limpar histórico',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => _confirmClear(context),
          ),
      ]),
      body: _body(
        loading: library.loading || (products.loading && products.all.isEmpty),
        error: library.error ?? products.error,
        isEmpty: list.isEmpty,
        onRetry: products.refresh,
        empty: const EmptyView(
          icon: Icons.history,
          title: 'Nenhum produto visto',
          hint: 'Os produtos que você abrir aparecerão aqui.',
        ),
        content: () => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Vistos recentemente',
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ),
            ProductGrid(products: list),
          ],
        ),
      ),
    );
  }
}

class FollowedStoresScreen extends StatelessWidget {
  const FollowedStoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final stores = context.watch<StoreProvider>();
    final products = context.watch<ProductProvider>();
    final list = <Store>[
      for (final id in library.followedStoreIds)
        ?stores.byId(id),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _appBar('Lojas que sigo'),
      body: _body(
        loading: library.loading || (stores.loading && stores.all.isEmpty),
        error: library.error ?? stores.error,
        isEmpty: list.isEmpty,
        onRetry: stores.refresh,
        empty: const EmptyView(
          icon: Icons.storefront_outlined,
          title: 'Você ainda não segue nenhuma loja',
          hint: 'Abra a vitrine de uma loja e toque em "Seguir".',
        ),
        content: () => ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final store = list[i];
            final count = products.byStore(store.id).length;
            return ListTile(
              leading: StoreAvatar(store: store),
              title: Text(store.name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${store.segment} • $count ${count == 1 ? 'produto' : 'produtos'}',
              ),
              trailing: IconButton(
                tooltip: 'Deixar de seguir',
                icon: const Icon(Icons.person_remove_outlined),
                onPressed: () =>
                    context.read<LibraryProvider>().toggleFollow(store.id),
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => StoreScreen(store: store)),
              ),
            );
          },
        ),
      ),
    );
  }
}
