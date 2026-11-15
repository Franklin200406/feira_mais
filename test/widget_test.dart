import 'package:feiramais_pi/models/product.dart';
import 'package:feiramais_pi/utils/formatters.dart';
import 'package:feiramais_pi/utils/product_filter.dart';
import 'package:feiramais_pi/utils/validators.dart' as v;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Product p(String id, String name, String cat, double price,
        {double? original, DateTime? at}) =>
    Product(
      id: id,
      storeId: 's',
      ownerId: 'o',
      name: name,
      category: cat,
      price: price,
      originalPrice: original,
      createdAt: at,
    );

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('formatters', () {
    test('formatPrice', () {
      expect(formatPrice(89.9), 'R\$ 89,90');
      expect(formatPrice(1299), 'R\$ 1.299,00');
    });
    test('parsePrice', () {
      expect(parsePrice('R\$ 89,90'), 89.9);
      expect(parsePrice('1.299,90'), 1299.9);
      expect(parsePrice('89.90'), 89.9);
      expect(parsePrice('abc'), isNull);
      expect(parsePrice(''), isNull);
    });
  });

  group('validators', () {
    test('required/email/password/phone/price/minLength', () {
      expect(v.required(' '), isNotNull);
      expect(v.required('x'), isNull);
      expect(v.email('a@b.com'), isNull);
      expect(v.email('abc'), isNotNull);
      expect(v.password('12345'), isNotNull);
      expect(v.password('123456'), isNull);
      expect(v.phone('(75) 99999-8888'), isNull);
      expect(v.phone('123'), isNotNull);
      expect(v.price('0'), isNotNull);
      expect(v.price('R\$ 10,50'), isNull);
      expect(v.minLength('ab', 3), isNotNull);
      expect(v.minLength('abc', 3), isNull);
    });
  });

  group('filterProducts', () {
    final items = [
      p('1', 'Fone Bluetooth', 'Eletrônicos', 90, original: 120,
          at: DateTime(2024, 1, 1)),
      p('2', 'Café Torrado', 'Mercado', 20, at: DateTime(2024, 3, 1)),
      p('3', 'Camiseta Básica', 'Moda', 50, original: 50),
      p('4', 'Cafeteira', 'Casa', 200, original: 250, at: DateTime(2024, 2, 1)),
    ];

    test('busca ignora caixa e acento', () {
      expect(filterProducts(items, query: 'CAFE').map((e) => e.id),
          ['2', '4']);
      expect(filterProducts(items, query: 'eletronicos').length, 0);
      expect(filterProducts(items, query: 'bluétooth').length, 1);
    });
    test('categoria, faixa de preço e promoção', () {
      expect(filterProducts(items, category: 'Moda').single.id, '3');
      expect(filterProducts(items, minPrice: 50, maxPrice: 100).map((e) => e.id),
          ['1', '3']);
      expect(filterProducts(items, onlyOnSale: true).map((e) => e.id),
          ['1', '4']);
    });
    test('ordenação', () {
      expect(filterProducts(items, sort: ProductSort.priceAsc).first.id, '2');
      expect(filterProducts(items, sort: ProductSort.priceDesc).first.id, '4');
      expect(
          filterProducts(items, sort: ProductSort.newest).map((e) => e.id),
          ['2', '4', '1', '3']);
    });
  });
}
