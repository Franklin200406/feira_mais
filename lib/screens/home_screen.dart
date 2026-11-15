import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/product_provider.dart';
import '../providers/store_provider.dart';
import '../widgets/state_views.dart';
import 'search_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/categories_screen.dart';
import '../screens/more_screen.dart';
import '../widgets/category_carousel.dart';
import '../widgets/outdoor_carousel.dart';
import '../widgets/product_grid.dart';

class HomeScreen extends StatefulWidget {
  final String initialCategory;

  const HomeScreen({
    super.key,
    this.initialCategory = 'Tudo',
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late String selectedCategory = widget.initialCategory;

  List<Product> _filtered(List<Product> all) {
    if (selectedCategory == 'Tudo') {
      return all;
    }

    return all
        .where((product) => product.category == selectedCategory)
        .toList();
  }

  Future<void> _refresh() async {
    final products = context.read<ProductProvider>();
    final stores = context.read<StoreProvider>();
    await Future.wait([products.refresh(), stores.refresh()]);
  }

  Widget _buildContent(ProductProvider products, StoreProvider stores) {
    if (products.loading && products.all.isEmpty) {
      return const ProductGridSkeleton();
    }

    if (products.error != null && products.all.isEmpty) {
      return ErrorView(message: products.error!, onRetry: _refresh);
    }

    if (products.all.isEmpty) {
      return const EmptyView(
        icon: Icons.storefront_outlined,
        title: 'Ainda não há produtos por aqui',
        hint: 'Cadastre sua loja e seus produtos na Central do Vendedor '
            '(menu Mais) para aparecerem na vitrine.',
      );
    }

    final visible = _filtered(products.all);
    final saleProducts = visible.where((p) => p.isOnSale).toList();
    final regularProducts = visible.where((p) => !p.isOnSale).toList();
    final carouselStores = stores.topSellers.isNotEmpty
        ? stores.topSellers
        : stores.all.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedCategory == 'Tudo' && carouselStores.isNotEmpty) ...[
          OutdoorCarousel(stores: carouselStores),
          const SizedBox(height: 24),
        ],
        if (visible.isEmpty)
          const EmptyView(
            icon: Icons.search_off,
            title: 'Nenhum produto nesta categoria',
          ),
        if (saleProducts.isNotEmpty) ...[
          _buildSectionTitle('Ofertas'),
          ProductGrid(products: saleProducts),
          const SizedBox(height: 28),
        ],
        if (regularProducts.isNotEmpty) ...[
          _buildSectionTitle('Produtos'),
          ProductGrid(products: regularProducts),
        ],
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void selectCategory(String category) {
    setState(() {
      selectedCategory = category;
    });
  }

  void _showProfilePopup(BuildContext context) {
  final auth = context.read<AuthProvider>();
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar perfil',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (
      context,
      animation,
      secondaryAnimation,
    ) {
      return Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).pop();
                },
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 5,
                    sigmaY: 5,
                  ),
                  child: Container(
                    color: Colors.black.withValues(
                      alpha: 0.30,
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    28,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.deepPurple,
                              child: Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    auth.profile?.name ?? 'Usuário Feira +',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    auth.user?.email ??
                                        'Nenhuma conta conectada',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
    transitionBuilder: (
      context,
      animation,
      secondaryAnimation,
      child,
    ) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );

      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curvedAnimation),
        child: child,
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
final products = context.watch<ProductProvider>();
final stores = context.watch<StoreProvider>();

return Scaffold(
  backgroundColor: Colors.white,

  body: RefreshIndicator(
    onRefresh: _refresh,
    child: CustomScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [
      // Cabeçalho superior fixo
      SliverAppBar(
        pinned: true,
        floating: false,
        backgroundColor: Colors.deepPurple,
        elevation: 0,
        toolbarHeight: 76,
        automaticallyImplyLeading: false,
        titleSpacing: 12,
        title: Row(
          children: [
            // Foto de perfil
            GestureDetector(
              onTap: () {
              _showProfilePopup(context);
             },
               child: const CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white,
                child: Icon(
                Icons.person,
                color: Colors.deepPurple,
                size: 26,
              ),
            ),
          ),

            const SizedBox(width: 10),

            // Barra de pesquisa
            Expanded(
              child: TextField(
                readOnly: true,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SearchScreen(),
                    ),
                  );
                },
                decoration: InputDecoration(
                  hintText: 'Pesquisar produtos',
                  hintStyle: const TextStyle(
                    color: Colors.grey,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Colors.grey,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 0,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            // Notificações
           IconButton(
            onPressed: () {
             Navigator.push(
              context,
              MaterialPageRoute(
              builder: (context) => const NotificationsScreen(),
            ),
          );
        },
        icon: const Icon(
        Icons.notifications_none,
        color: Colors.white,
        size: 30,
         ),
        ),
          ],
        ),
      ),

      // Carrossel de categorias
      SliverPersistentHeader(
        floating: true,
        pinned: false,
        delegate: _CategoryHeaderDelegate(
          selectedCategory: selectedCategory,
          onCategorySelected: selectCategory,
        ),
      ),

      // Conteúdo da Home
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        sliver: SliverList(
          delegate: SliverChildListDelegate(
            [
              _buildContent(products, stores),
            ],
          ),
        ),
      ),
    ],
  ),
  ),

  // Barra de navegação inferior fixa
bottomNavigationBar: BottomNavigationBar(
  currentIndex: 0,
  type: BottomNavigationBarType.fixed,
  backgroundColor: Colors.white,
  selectedItemColor: Colors.orange,
  unselectedItemColor: Colors.black,
  onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CategoriesScreen(),
              ),
            );
          }

  if (index == 2) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CartScreen(),
      ),
    );
  }

  if (index == 3) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MoreScreen(),
      ),
    );
  }
},
  items: const [
    BottomNavigationBarItem(
      icon: Icon(Icons.home_outlined),
      activeIcon: Icon(Icons.home),
      label: 'Início',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.grid_view_outlined),
      activeIcon: Icon(Icons.grid_view),
      label: 'Categorias',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.shopping_cart_outlined),
      activeIcon: Icon(Icons.shopping_cart),
      label: 'Carrinho',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.menu),
      activeIcon: Icon(Icons.menu),
      label: 'Mais',
    ),
  ],
),

    );
  }
}

class _CategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  _CategoryHeaderDelegate({
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  double get minExtent => 52;

  @override
  double get maxExtent => 52;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return CategoryCarousel(
      selectedCategory: selectedCategory,
      onCategorySelected: onCategorySelected,
    );
  }

  @override
  bool shouldRebuild(covariant _CategoryHeaderDelegate oldDelegate) {
    return selectedCategory != oldDelegate.selectedCategory;
  }
}