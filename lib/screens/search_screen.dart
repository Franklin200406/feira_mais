import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';
import '../utils/categories.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/product_grid.dart';
import '../widgets/state_views.dart';

class SearchScreen extends StatefulWidget {
  final String? initialCategory;
  final String initialQuery;

  const SearchScreen({super.key, this.initialCategory, this.initialQuery = ''});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller;
  late final ProductProvider _provider;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _provider = context.read<ProductProvider>();
    // Evita notificar durante a construção da árvore.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider.clearFilters();
      if (widget.initialCategory != null) {
        _provider.setCategory(widget.initialCategory);
      }
      if (widget.initialQuery.isNotEmpty) {
        _provider.setQuery(widget.initialQuery);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    final provider = _provider;
    Future.microtask(provider.clearFilters);
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _provider.setQuery(value.trim());
    });
  }

  void _clearAll() {
    _debounce?.cancel();
    _controller.clear();
    _provider.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    final results = products.filtered;
    final hasSheetFilters = products.minPrice != null ||
        products.maxPrice != null ||
        products.onlyOnSale ||
        products.sort != ProductSort.relevance;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: widget.initialCategory == null,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (v) {
            _debounce?.cancel();
            _provider.setQuery(v.trim());
          },
          decoration: InputDecoration(
            hintText: 'Pesquisar produtos',
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            onPressed: () => FilterSheet.show(context),
            icon: Badge(
              isLabelVisible: hasSheetFilters,
              backgroundColor: Colors.orange,
              child: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Todas'),
                    selected: products.category == null,
                    onSelected: (_) => _provider.setCategory(null),
                  ),
                ),
                for (final c in productCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: products.category == c,
                      onSelected: (selected) =>
                          _provider.setCategory(selected ? c : null),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildBody(products, results)),
        ],
      ),
    );
  }

  Widget _buildBody(ProductProvider products, List<Product> results) {
    if (products.loading && products.all.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: ProductGridSkeleton(),
      );
    }
    if (products.error != null && products.all.isEmpty) {
      return ErrorView(message: products.error!, onRetry: products.refresh);
    }
    if (results.isEmpty) {
      return EmptyView(
        icon: Icons.search_off,
        title: 'Nenhum produto encontrado',
        hint: products.hasActiveFilters
            ? 'Tente outros termos ou remova alguns filtros.'
            : 'Ainda não há produtos cadastrados.',
        action: products.hasActiveFilters
            ? OutlinedButton(
                onPressed: _clearAll,
                child: const Text('Limpar filtros'),
              )
            : null,
      );
    }
    final count = results.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            count == 1 ? '1 resultado' : '$count resultados',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
          ),
        ),
        ProductGrid(products: results),
      ],
    );
  }
}
