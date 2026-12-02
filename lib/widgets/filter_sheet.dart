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
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();

  String _fmt(double v) => v.toStringAsFixed(0);

  void _syncFields() {
    _minCtrl.text = _range.start <= 0 ? '' : _fmt(_range.start);
    _maxCtrl.text = _range.end >= _limit ? '' : _fmt(_range.end);
  }

  /// Digitar o valor é mais preciso que o slider quando o teto é alto.
  void _onFieldChanged() {
    final min = parsePrice(_minCtrl.text) ?? 0;
    final max = parsePrice(_maxCtrl.text) ?? _limit;
    final start = min.clamp(0, _limit).toDouble();
    final end = max.clamp(start, _limit).toDouble();
    setState(() => _range = RangeValues(start, end));
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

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
    _syncFields();
  }

  void _reset() {
    setState(() {
      _range = RangeValues(0, _limit);
      _syncFields();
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
                onChanged: (v) => setState(() {
                  _range = v;
                  _syncFields();
                }),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: priceInputFormatters,
                      onChanged: (_) => _onFieldChanged(),
                      decoration: InputDecoration(
                        labelText: 'Mínimo',
                        prefixText: 'R\$ ',
                        hintText: formatPrice(0).replaceAll('R\$ ', ''),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _maxCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: priceInputFormatters,
                      onChanged: (_) => _onFieldChanged(),
                      decoration: InputDecoration(
                        labelText: 'Máximo',
                        prefixText: 'R\$ ',
                        hintText: _fmt(_limit),
                        isDense: true,
                      ),
                    ),
                  ),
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
