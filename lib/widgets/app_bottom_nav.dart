import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/cart_provider.dart';
import '../screens/cart_screen.dart';
import '../screens/categories_screen.dart';
import '../screens/more_screen.dart';

/// Barra inferior compartilhada por Início, Categorias, Carrinho e Mais.
///
/// Trocar de aba volta para a Home (raiz) e empilha só a aba escolhida, então
/// a pilha de navegação nunca passa de 2 telas e o "voltar" sempre leva à
/// Home.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex});

  final int currentIndex;

  static Widget? _screenFor(int index) => switch (index) {
        1 => const CategoriesScreen(),
        2 => const CartScreen(),
        3 => const MoreScreen(),
        _ => null,
      };

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    final screen = _screenFor(index);
    if (screen != null) {
      navigator.push(MaterialPageRoute(builder: (_) => screen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.select<CartProvider, int>((c) => c.itemCount);
    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: Colors.orange,
      unselectedItemColor: Colors.black,
      onTap: (i) => _onTap(context, i),
      items: [
        const BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Início',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.grid_view_outlined),
          activeIcon: Icon(Icons.grid_view),
          label: 'Categorias',
        ),
        BottomNavigationBarItem(
          icon: Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
          activeIcon: Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            child: const Icon(Icons.shopping_cart),
          ),
          label: 'Carrinho',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.menu),
          label: 'Mais',
        ),
      ],
    );
  }
}
