import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../models/store.dart';
import '../providers/auth_provider.dart';
import '../providers/library_provider.dart';
import '../providers/product_provider.dart';
import '../providers/store_provider.dart';
import '../utils/product_filter.dart';
import '../widgets/product_grid.dart';
import '../widgets/state_views.dart';
import '../widgets/store_avatar.dart';
import 'store_form_screen.dart';
import '../utils/app_image.dart';

// Vitrine com todos os produtos de uma loja
class StoreScreen extends StatefulWidget {
  final Store store;

  const StoreScreen({super.key, required this.store});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    // Usa a versão mais recente da loja (ex.: após edição)
    final store =
        context.watch<StoreProvider>().byId(widget.store.id) ?? widget.store;
    final productProvider = context.watch<ProductProvider>();
    final isOwner = context.watch<AuthProvider>().user?.uid == store.ownerId;

    final storeProducts = productProvider.byStore(store.id);
    final q = normalizeText(_query);
    final shown = q.isEmpty
        ? storeProducts
        : storeProducts
            .where((p) => normalizeText(p.name).contains(q))
            .toList();
    final saleProducts = shown.where((p) => p.isOnSale).toList();
    final regularProducts = shown.where((p) => !p.isOnSale).toList();

    return Scaffold(
      backgroundColor: Colors.white,

      body: CustomScrollView(
        slivers: [
          // Topo com a foto da loja
          SliverAppBar(
            pinned: true,
            expandedHeight: 200,
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(
              store.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Lojas criadas pelo usuário podem não ter foto
                  if (store.imageUrl.isEmpty)
                    Container(color: store.color)
                  else
                    appImage(
                      store.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(color: store.color);
                      },
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.deepPurple.withValues(alpha: 0.85),
                          Colors.black.withValues(alpha: 0.25),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Nome e segmento da loja
                Row(
                  children: [
                    StoreAvatar(store: store, radius: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            store.segment,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isOwner) _FollowButton(storeId: store.id),
                  ],
                ),

                const SizedBox(height: 16),

                // Destaque de vendas do trimestre
                if (store.isTopSeller) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.emoji_events, color: Colors.orange),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${store.salesRank}ª loja que mais vendeu no '
                            'trimestre${store.quarterlyOrders == null ? '' : ' • ${store.quarterlyOrders} pedidos'}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Informações da loja
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _StoreInfoRow(
                        icon: Icons.location_on_outlined,
                        text: '${store.address} – Feira de Santana, BA',
                      ),
                      if (store.phone.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _StoreInfoRow(
                          icon: Icons.phone_outlined,
                          text: store.phone,
                        ),
                      ],
                      if (store.slogan.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _StoreInfoRow(
                          icon: Icons.storefront_outlined,
                          text: store.slogan,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _StoreInfoRow(
                        icon: Icons.shopping_bag_outlined,
                        text: storeProducts.length == 1
                            ? '1 produto na vitrine'
                            : '${storeProducts.length} produtos na vitrine',
                      ),
                    ],
                  ),
                ),

                if (isOwner) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StoreFormScreen(store: store),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar loja'),
                  ),
                ],

                const SizedBox(height: 24),

                if (productProvider.loading && storeProducts.isEmpty)
                  const ProductGridSkeleton(count: 4)
                else if (storeProducts.isEmpty)
                  const EmptyView(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Esta loja ainda não tem produtos na vitrine.',
                  )
                else ...[
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Buscar nesta loja',
                      prefixIcon: Icon(Icons.search),
                      contentPadding: EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (shown.isEmpty)
                    const EmptyView(
                      icon: Icons.search_off,
                      title: 'Nenhum produto encontrado',
                    ),
                ],

                // Produtos em promoção
                if (saleProducts.isNotEmpty) ...[
                  const _SectionTitle(title: 'Ofertas da loja'),
                  ProductGrid(products: saleProducts),
                  const SizedBox(height: 28),
                ],

                // Produtos sem promoção
                if (regularProducts.isNotEmpty) ...[
                  const _SectionTitle(title: 'Produtos'),
                  ProductGrid(products: regularProducts),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreInfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _StoreInfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.deepPurple.shade50,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: Colors.deepPurple),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade800),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
    );
  }
}


/// Seguir / deixar de seguir a loja (Realtime Database: follows/{uid}).
class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.storeId});

  final String storeId;

  Future<void> _toggle(BuildContext context) async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final now = await library.toggleFollow(storeId);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(switch (now) {
        true => 'Você está seguindo esta loja',
        false => 'Você deixou de seguir esta loja',
        null => library.error ?? 'Não foi possível atualizar',
      }),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final following =
        context.select<LibraryProvider, bool>((l) => l.isFollowing(storeId));
    return following
        ? OutlinedButton.icon(
            onPressed: () => _toggle(context),
            // O tema usa largura infinita nos botões; aqui ele fica compacto.
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Seguindo'),
          )
        : FilledButton.icon(
            onPressed: () => _toggle(context),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.orange,
              minimumSize: const Size(0, 40),
            ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Seguir'),
          );
  }
}
