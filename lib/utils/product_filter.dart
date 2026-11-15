import '../models/product.dart';

enum ProductSort { relevance, priceAsc, priceDesc, newest }

extension ProductSortLabel on ProductSort {
  String get label {
    switch (this) {
      case ProductSort.relevance:
        return 'Relevância';
      case ProductSort.priceAsc:
        return 'Menor preço';
      case ProductSort.priceDesc:
        return 'Maior preço';
      case ProductSort.newest:
        return 'Mais recentes';
    }
  }
}

const _accentMap = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n',
};

/// Minúsculas e sem acentos, para buscas case/acento-insensíveis.
String normalizeText(String input) {
  final lower = input.toLowerCase().trim();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_accentMap[ch] ?? ch);
  }
  return buffer.toString();
}

/// Função pura (sem Firebase) que aplica busca, categoria, faixa de preço,
/// promoções e ordenação. A ordem de `relevance` é a ordem original da lista,
/// com produtos cujo nome começa pela busca primeiro quando há busca.
List<Product> filterProducts(
  List<Product> products, {
  String query = '',
  String? category,
  double? minPrice,
  double? maxPrice,
  bool onlyOnSale = false,
  ProductSort sort = ProductSort.relevance,
}) {
  final q = normalizeText(query);
  final result = products.where((p) {
    if (q.isNotEmpty && !normalizeText(p.name).contains(q)) return false;
    if (category != null && p.category != category) return false;
    if (minPrice != null && p.price < minPrice) return false;
    if (maxPrice != null && p.price > maxPrice) return false;
    if (onlyOnSale && !p.isOnSale) return false;
    return true;
  }).toList();

  switch (sort) {
    case ProductSort.relevance:
      if (q.isNotEmpty) {
        final starts = <Product>[];
        final others = <Product>[];
        for (final p in result) {
          (normalizeText(p.name).startsWith(q) ? starts : others).add(p);
        }
        return [...starts, ...others];
      }
      break;
    case ProductSort.priceAsc:
      result.sort((a, b) => a.price.compareTo(b.price));
      break;
    case ProductSort.priceDesc:
      result.sort((a, b) => b.price.compareTo(a.price));
      break;
    case ProductSort.newest:
      result.sort((a, b) {
        final da = a.createdAt;
        final db = b.createdAt;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
      break;
  }
  return result;
}
