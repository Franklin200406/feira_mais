import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/product_provider.dart';
import '../utils/formatters.dart';
import '../utils/product_filter.dart';

/// Folha de filtros (faixa de preço, promoções e ordenação).
class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const FilterSheet(),
    );
  }

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final double _limit;
  late RangeValues _range;
  late bool _onlyOnSale;
  late ProductSort _sort;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProductProvider>();
    var highest = 0.0;
    for (final p in provider.all) {
      if (p.price > highest) highest = p.price;
    }
    if (provider.maxPrice != null && provider.maxPrice! > highest) {
      highest = provider.maxPrice!;
    }
    _limit = highest < 100 ? 100.0 : (highest / 10).ceil() * 10.0;
    _range = RangeValues(
      (provider.minPrice ?? 0).clamp(0, _limit).toDouble(),
      (provider.maxPrice ?? _limit).clamp(0, _limit).toDouble(),
    );
    _onlyOnSale = provider.onlyOnSale;
    _sort = provider.sort;
  }

  void _reset() {
    setState(() {
      _range = RangeValues(0, _limit);
      _onlyOnSale = false;
      _sort = ProductSort.relevance;
    });
  }

  void _apply() {
    final provider = context.read<ProductProvider>();
    final min = _range.start <= 0 ? null : _range.start;
    final max = _range.end >= _limit ? null : _range.end;
    provider.setPriceRange(min, max);
    provider.setOnlyOnSale(_onlyOnSale);
    provider.setSort(_sort);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filtros',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: const Text('Limpar filtros'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Faixa de preço',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              RangeSlider(
                values: _range,
                min: 0,
                max: _limit,
                divisions: (_limit / 10).round().clamp(1, 200),
                activeColor: Colors.deepPurple,
                labels: RangeLabels(
                  formatPrice(_range.start),
                  formatPrice(_range.end),
                ),
                onChanged: (v) => setState(() => _range = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatPrice(_range.start)),
                  Text(formatPrice(_range.end)),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Apenas promoções'),
                value: _onlyOnSale,
                activeThumbColor: Colors.deepPurple,
                onChanged: (v) => setState(() => _onlyOnSale = v),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ordenar por',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final option in ProductSort.values)
                    ChoiceChip(
                      label: Text(option.label),
                      selected: _sort == option,
                      onSelected: (_) => setState(() => _sort = option),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'Aplicar filtros',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
