import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/library_provider.dart';
import '../providers/product_provider.dart';
import '../providers/store_provider.dart';
import '../utils/formatters.dart';
import '../widgets/store_avatar.dart';
import '../widgets/product_image.dart';
import 'cart_screen.dart';
import 'store_screen.dart';
import '../utils/app_image.dart';

class ProductScreen extends StatefulWidget {
  final Product product;

  const ProductScreen({super.key, required this.product});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  int quantity = 1;
  late final Stream<int> _views;

  @override
  void initState() {
    super.initState();
    final library = context.read<LibraryProvider>();
    _views = library.watchViews(widget.product.id);
    // Histórico do usuário + contador de visualizações (Realtime Database).
    library.registerView(widget.product.id);
  }

  Future<void> _toggleFavorite() async {
    final messenger = ScaffoldMessenger.of(context);
    final library = context.read<LibraryProvider>();
    final added = await library.toggleFavorite(widget.product.id);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(switch (added) {
        true => 'Adicionado aos favoritos',
        false => 'Removido dos favoritos',
        null => library.error ?? 'Não foi possível atualizar os favoritos',
      }),
    ));
  }

  // Versão mais recente do produto (reflete edições), com fallback ao recebido
  Product get product =>
      context.watch<ProductProvider>().byId(widget.product.id) ??
      widget.product;

  int? get discountPercentage {
    final original = product.originalPrice;
    final promotional = product.price;

    if (original == null || original <= 0) {
      return null;
    }

    final discount = ((original - promotional) / original * 100).round();
    return discount > 0 ? discount : null;
  }

  void _addToCart() {
    final product = context.read<ProductProvider>().byId(widget.product.id) ??
        widget.product;
    context.read<CartProvider>().add(product, quantity: quantity);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.deepPurple,
        behavior: SnackBarBehavior.floating,
        content: Text(
          '$quantity x ${product.name} adicionado ao carrinho',
        ),
        action: SnackBarAction(
          label: 'Ver',
          textColor: Colors.orange,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CartScreen()),
            );
          },
        ),
      ),
    );
  }

  // Abre as fotos do produto em tela cheia, com zoom
  void _openImageViewer(int initialIndex) {
    final images = product.descriptionImages;

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (context) {
        return Dialog.fullscreen(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              PageView.builder(
                controller: PageController(initialPage: initialIndex),
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return InteractiveViewer(
                    child: Center(
                      child: appImage(
                        images[index],
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.image_not_supported_outlined,
                            size: 100,
                            color: Colors.grey,
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSellerCard() {
    final store = context.watch<StoreProvider>().byId(product.storeId);

    if (store == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.storefront_outlined, color: Colors.grey.shade600),
            const SizedBox(width: 12),
            Text(
              'Loja indisponível',
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.grey.shade100,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => StoreScreen(store: store)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              StoreAvatar(store: store, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vendido por',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      store.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Ver vitrine da loja',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.deepPurple.shade400,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.deepPurple),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = this.product;
    final discount = discountPercentage;

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Produto',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Builder(builder: (context) {
            final fav = context
                .select<LibraryProvider, bool>((l) => l.isFavorite(product.id));
            return IconButton(
              tooltip: fav ? 'Remover dos favoritos' : 'Adicionar aos favoritos',
              onPressed: _toggleFavorite,
              icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                  color: fav ? Colors.orange : Colors.white),
            );
          }),
          IconButton(
            tooltip: 'Carrinho',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CartScreen()),
              );
            },
            icon: Badge(
              isLabelVisible: context.watch<CartProvider>().itemCount > 0,
              label: Text('${context.watch<CartProvider>().itemCount}'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Imagem de capa do produto
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              children: [
                ProductImage(
                  imageUrl: product.imageUrl,
                  iconSize: 100,
                  borderRadius: 14,
                ),
                if (discount != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '-$discount%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Nome do produto
          Text(
            product.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 6),

          // Visualizações em tempo real (Realtime Database)
          StreamBuilder<int>(
            stream: _views,
            builder: (context, snap) {
              final views = snap.data ?? 0;
              return Row(
                children: [
                  Icon(Icons.visibility_outlined,
                      size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    views == 1 ? '1 visualização' : '$views visualizações',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 12),

          // Preço original (só para produtos em promoção)
          if (product.isOnSale) ...[
            Text(
              formatPrice(product.originalPrice!),
              style: const TextStyle(
                fontSize: 15,
                color: Colors.grey,
                decoration: TextDecoration.lineThrough,
              ),
            ),
            const SizedBox(height: 2),
          ],

          // Preço de venda
          Text(
            formatPrice(product.price),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.deepPurple,
            ),
          ),

          const SizedBox(height: 20),

          // Loja que vende o produto
          _buildSellerCard(),

          const SizedBox(height: 20),

          // Quantidade
          Row(
            children: [
              const Text(
                'Quantidade',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: quantity > 1
                          ? () {
                              setState(() {
                                quantity--;
                              });
                            }
                          : null,
                      icon: const Icon(Icons.remove),
                      color: Colors.deepPurple,
                    ),
                    Text(
                      '$quantity',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          quantity++;
                        });
                      },
                      icon: const Icon(Icons.add),
                      color: Colors.deepPurple,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Descrição
          Container(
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
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.info_outline,
                        color: Colors.deepPurple,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Descrição',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  product.description.isEmpty
                      ? 'Sem descrição.'
                      : product.description,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),

          // Imagens de descrição do produto
          if (product.descriptionImages.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Fotos do produto',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: product.descriptionImages.length,
                separatorBuilder: (context, index) {
                  return const SizedBox(width: 12);
                },
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      _openImageViewer(index);
                    },
                    child: SizedBox(
                      width: 220,
                      child: ProductImage(
                        imageUrl: product.descriptionImages[index],
                        borderRadius: 14,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),

      // Botão de adicionar ao carrinho
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: ElevatedButton.icon(
            onPressed: _addToCart,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text(
              'Adicionar ao carrinho',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}
