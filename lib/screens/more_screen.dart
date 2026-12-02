import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/library_provider.dart';
import 'categories_screen.dart';
import 'library_screens.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';
import 'seller_central_screen.dart';
import 'store_form_screen.dart';
import '../widgets/app_bottom_nav.dart';


class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  static const List<String> categories = [
    'Tudo',
    'Mercado',
    'Moda',
    'Celulares',
    'Eletrônicos',
    'Casa',
    'Beleza',
    'Esportes',
    'Informática',
    'Acessórios',
  ];

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  static Widget? _count(int n) => n == 0
      ? null
      : Text('$n', style: const TextStyle(color: Colors.grey, fontSize: 14));

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    return Scaffold(
      backgroundColor: Colors.white,

      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: false,
            floating: true,
            backgroundColor: Colors.deepPurple,
            elevation: 0,
            automaticallyImplyLeading: false,
            expandedHeight: 96,
            toolbarHeight: 96,

            titleSpacing: 16,

            title: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.person,
                    color: Colors.deepPurple,
                    size: 32,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.watch<AuthProvider>().profile?.name ??
                            'Usuário Feira +',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 2),

                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProfileScreen(),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text(
                          'Meu Perfil >',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(
              vertical: 8,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                [
                  _MoreMenuItem(
                    icon: Icons.home_outlined,
                    title: 'Início',
                    onTap: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  ),

                  _MoreMenuItem(
                    icon: Icons.notifications_none,
                    title: 'Notificações',
                    onTap: () => _open(context, const NotificationsScreen()),
                  ),

                  _MoreMenuItem(
                    icon: Icons.receipt_long_outlined,
                    title: 'Meus pedidos',
                    onTap: () => _open(context, const OrdersScreen()),
                  ),

                  _MoreMenuItem(
                    icon: Icons.favorite_border,
                    title: 'Favoritos',
                    trailing: _count(library.favoriteIds.length),
                    onTap: () => _open(context, const FavoritesScreen()),
                  ),

                  _MoreMenuItem(
                    icon: Icons.history,
                    title: 'Histórico',
                    onTap: () => _open(context, const HistoryScreen()),
                  ),

                  _MoreMenuItem(
                    icon: Icons.storefront_outlined,
                    title: 'Lojas que sigo',
                    trailing: _count(library.followedStoreIds.length),
                    onTap: () => _open(context, const FollowedStoresScreen()),
                  ),

                  const _SectionDivider(),

                  ...categories.map(
                    (category) {
                      return _MoreMenuItem(
                        icon: CategoriesScreen.categoryIcons[category] ??
                            Icons.category_outlined,
                        title: category,
                        onTap: () => _open(
                          context,
                          SearchScreen(
                            initialCategory:
                                category == 'Tudo' ? null : category,
                          ),
                        ),
                      );
                    },
                  ),

                  const _SectionDivider(),

                  _MoreMenuItem(
                    icon: Icons.sell_outlined,
                    title: 'Vender',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StoreFormScreen(),
                        ),
                      );
                    },
                  ),

                  _MoreMenuItem(
                    icon: Icons.store_outlined,
                    title: 'Central de Vendedores',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SellerCentralScreen(),
                        ),
                      );
                    },
                  ),


                  const _SectionDivider(),

                  _MoreMenuItem(
                    icon: Icons.person_outline,
                    title: 'Meu perfil',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                  ),

                  _MoreMenuItem(
                    icon: Icons.logout,
                    title: 'Sair',
                    onTap: () => confirmLogout(context),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }
}

class _MoreMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  const _MoreMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 25,
                color: Colors.black,
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 8,
      ),
      child: Divider(
        height: 1,
        color: Colors.grey.shade300,
      ),
    );
  }
}
