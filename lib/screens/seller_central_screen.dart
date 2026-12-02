import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/store.dart';
import '../providers/auth_provider.dart';
import '../providers/product_provider.dart';
import '../providers/store_provider.dart';
import '../utils/formatters.dart';
import 'product_form_screen.dart';
import 'store_form_screen.dart';
import 'store_screen.dart';
import '../utils/app_image.dart';

/// Central do Vendedor: lojas do usuário logado e gestão de produtos.
class SellerCentralScreen extends StatelessWidget {
  const SellerCentralScreen({super.key});

  void _openCreateStore(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StoreFormScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stores = context.watch<StoreProvider>();
    final profile = context.watch<AuthProvider>().profile;
    final mine = stores.mine;

    Widget body;
    if (stores.loading && stores.all.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (stores.error != null && mine.isEmpty) {
      body = _ErrorView(message: stores.error!, onRetry: stores.refresh);
    } else if (mine.isEmpty) {
      body = RefreshIndicator(
        onRefresh: stores.refresh,
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: _EmptyView(onCreate: () => _openCreateStore(context)),
            ),
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: stores.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            if (profile != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(radius: 24, child: Icon(Icons.person)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(profile.name,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          Text(
                            [profile.email, profile.phone]
                                .where((e) => e.isNotEmpty)
                                .join(' • '),
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (stores.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(stores.error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            Text(
              mine.length == 1 ? 'Minha loja' : 'Minhas lojas (${mine.length})',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            for (final store in mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ManagedStoreCard(store: store),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Central do Vendedor')),
      body: body,
      floatingActionButton: mine.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openCreateStore(context),
              icon: const Icon(Icons.add_business),
              label: const Text('Nova loja'),
            ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storefront_outlined,
                size: 72, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 20),
            const Text(
              'Você ainda não possui lojas',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'Crie sua loja para começar a vender e gerenciar seus produtos.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_business),
              label: const Text('Criar minha loja'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 56, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Imagem de rede com loading e fallback.
class _NetImage extends StatelessWidget {
  const _NetImage({
    required this.url,
    required this.size,
    required this.radius,
    this.fallback,
    this.background,
  });

  final String url;
  final double size;
  final double radius;
  final Widget? fallback;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: background ?? Colors.grey.shade200,
      alignment: Alignment.center,
      child: fallback ?? const Icon(Icons.image_outlined, color: Colors.grey),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? placeholder
          : appImage(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : placeholder,
              errorBuilder: (context, e, s) => placeholder,
            ),
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  return result == true;
}

class _ManagedStoreCard extends StatefulWidget {
  const _ManagedStoreCard({required this.store});

  final Store store;

  @override
  State<_ManagedStoreCard> createState() => _ManagedStoreCardState();
}

class _ManagedStoreCardState extends State<_ManagedStoreCard> {
  bool _deleting = false;

  Future<void> _delete() async {
    final store = widget.store;
    final provider = context.read<StoreProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    final ok = await _confirm(
      context,
      title: 'Excluir loja',
      message: 'Tem certeza que deseja excluir a loja "${store.name}"? '
          'Todos os produtos dela também serão apagados. '
          'Essa ação não pode ser desfeita.',
    );
    if (!ok || !mounted) return;
    setState(() => _deleting = true);
    final success = await provider.delete(store.id);
    if (!mounted) return;
    setState(() => _deleting = false);
    messenger.showSnackBar(SnackBar(
      backgroundColor: success ? null : errorColor,
      content: Text(success
          ? (provider.takeNotice() ?? 'Loja "${store.name}" excluída.')
          : (provider.error ?? 'Não foi possível excluir a loja.')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final count = context.select<ProductProvider, int>(
      (p) => p.all.where((e) => e.storeId == store.id).length,
    );
    final grey = Colors.grey.shade700;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _NetImage(
                url: store.imageUrl,
                size: 52,
                radius: 26,
                background: store.color,
                fallback: Text(
                  store.initials,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(store.name,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(store.segment,
                        style: TextStyle(fontSize: 14, color: grey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 18, color: grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(store.address,
                    style: TextStyle(fontSize: 13, color: grey)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.shopping_bag_outlined, size: 18, color: grey),
              const SizedBox(width: 6),
              Text(
                count == 1
                    ? '1 produto cadastrado'
                    : '$count produtos cadastrados',
                style: TextStyle(fontSize: 13, color: grey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _deleting
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _StoreProductsScreen(storeId: store.id),
                      ),
                    ),
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Gerenciar produtos'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _deleting
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StoreScreen(store: store),
                            ),
                          ),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Vitrine'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _deleting
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StoreFormScreen(store: store),
                            ),
                          ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Editar'),
                ),
              ),
              const SizedBox(width: 4),
              _deleting
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      onPressed: _delete,
                      tooltip: 'Excluir loja',
                      icon: Icon(Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Produtos de uma loja: editar, excluir e criar.
class _StoreProductsScreen extends StatelessWidget {
  const _StoreProductsScreen({required this.storeId});

  final String storeId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreProvider>().byId(storeId);
    final products = context.watch<ProductProvider>();

    if (store == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Produtos')),
        body: const Center(child: Text('Esta loja não existe mais.')),
      );
    }

    final items = products.byStore(storeId);

    Widget body;
    if (products.loading && products.all.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (products.error != null && items.isEmpty) {
      body = _ErrorView(message: products.error!, onRetry: products.refresh);
    } else if (items.isEmpty) {
      body = RefreshIndicator(
        onRefresh: products.refresh,
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 64, color: Colors.grey.shade500),
                      const SizedBox(height: 16),
                      const Text(
                        'Nenhum produto cadastrado',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Adicione o primeiro produto desta loja.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => _openForm(context, store),
                        icon: const Icon(Icons.add),
                        label: const Text('Novo produto'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: products.refresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: items.length,
          separatorBuilder: (context, i) => const SizedBox(height: 10),
          itemBuilder: (context, i) =>
              _ProductTile(product: items[i], store: store),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(store.name)),
      body: body,
      floatingActionButton: items.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(context, store),
              icon: const Icon(Icons.add),
              label: const Text('Novo produto'),
            ),
    );
  }

  void _openForm(BuildContext context, Store store) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(store: store)),
    );
  }
}

class _ProductTile extends StatefulWidget {
  const _ProductTile({required this.product, required this.store});

  final Product product;
  final Store store;

  @override
  State<_ProductTile> createState() => _ProductTileState();
}

class _ProductTileState extends State<_ProductTile> {
  bool _deleting = false;

  Future<void> _delete() async {
    final product = widget.product;
    final provider = context.read<ProductProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    final ok = await _confirm(
      context,
      title: 'Excluir produto',
      message: 'Tem certeza que deseja excluir "${product.name}"? '
          'Essa ação não pode ser desfeita.',
    );
    if (!ok || !mounted) return;
    setState(() => _deleting = true);
    final success = await provider.delete(product.id);
    if (!mounted) return;
    setState(() => _deleting = false);
    messenger.showSnackBar(SnackBar(
      backgroundColor: success ? null : errorColor,
      content: Text(success
          ? (provider.takeNotice() ?? 'Produto "${product.name}" excluído.')
          : (provider.error ?? 'Não foi possível excluir o produto.')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _NetImage(url: p.imageUrl, size: 64, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(p.category,
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(formatPrice(p.price),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    if (p.isOnSale) ...[
                      const SizedBox(width: 6),
                      Text(
                        formatPrice(p.originalPrice!),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar produto',
            onPressed: _deleting
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductFormScreen(
                            store: widget.store, product: p),
                      ),
                    ),
            icon: const Icon(Icons.edit_outlined),
          ),
          _deleting
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  tooltip: 'Excluir produto',
                  onPressed: _delete,
                  icon: Icon(Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error),
                ),
        ],
      ),
    );
  }
}
