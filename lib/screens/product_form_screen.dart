import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/store.dart';
import '../providers/product_provider.dart';
import '../utils/categories.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart' as v;
import '../widgets/image_picker_field.dart';
import '../utils/app_image.dart';
import '../services/storage_service.dart';
import '../utils/firebase_errors.dart';

/// Criar ou editar um produto de uma loja.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, required this.store, this.product});

  final Store store;

  /// Produto a editar; nulo quando é um produto novo.
  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  static const int _maxExtra = 3;

  final _formKey = GlobalKey<FormState>();
  // Depois da 1ª tentativa de envio, os erros somem assim que o campo é
  // corrigido.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  final _storage = StorageService();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _originalController = TextEditingController();
  final _descController = TextEditingController();

  String? _category;
  XFile? _cover;
  bool _coverError = false;
  final List<XFile> _extras = [];
  late List<String> _existingExtras;
  bool _saving = false;

  bool get _isEditing => widget.product != null;

  List<String> get _categories {
    final current = widget.product?.category;
    if (current != null &&
        current.isNotEmpty &&
        !productCategories.contains(current)) {
      return [...productCategories, current];
    }
    return productCategories;
  }

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _existingExtras = [...?p?.descriptionImages];
    if (p != null) {
      _nameController.text = p.name;
      _priceController.text = _fmt(p.price);
      if (p.originalPrice != null) {
        _originalController.text = _fmt(p.originalPrice!);
      }
      _descController.text = p.description;
      _category = p.category.isEmpty ? null : p.category;
    }
  }

  String _fmt(double value) => value.toStringAsFixed(2).replaceAll('.', ',');

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _originalController.dispose();
    _descController.dispose();
    super.dispose();
  }

  String? _validateOriginal(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final original = parsePrice(value);
    if (original == null) return 'Preço inválido';
    final price = parsePrice(_priceController.text);
    if (price != null && original <= price) {
      return 'Deve ser maior que o preço atual';
    }
    return null;
  }

  Future<void> _addExtra() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar foto'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      // Mesma compressão da capa: garante que o documento caiba no Firestore.
      final picked = await _storage.pick(source);
      if (picked != null && mounted) setState(() => _extras.add(picked));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                e is ImageTooLargeException || e is InvalidImageException
                    ? translateError(e)
                    : 'Não foi possível acessar a imagem.'),
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    if (!valid) _autovalidate = AutovalidateMode.onUserInteraction;
    final hasCover = _cover != null || (widget.product?.imageUrl ?? '').isNotEmpty;
    setState(() => _coverError = !hasCover);
    if (!valid || !hasCover) return;

    final provider = context.read<ProductProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    setState(() => _saving = true);

    final base = widget.product;
    final original = parsePrice(_originalController.text);
    final product = Product(
      id: base?.id ?? '',
      storeId: widget.store.id,
      ownerId: base?.ownerId ?? widget.store.ownerId,
      name: _nameController.text.trim(),
      category: _category!,
      price: parsePrice(_priceController.text)!,
      originalPrice: original,
      description: _descController.text.trim(),
      imageUrl: base?.imageUrl ?? '',
      descriptionImages: _existingExtras,
      createdAt: base?.createdAt,
    );

    final ok = _isEditing
        ? await provider.update(
            original == null
                ? product.copyWith(clearOriginalPrice: true)
                : product,
            image: _cover,
            descriptionFiles: _extras,
          )
        : await provider.create(
            product,
            image: _cover,
            descriptionFiles: _extras,
          );

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      messenger.showSnackBar(SnackBar(
        content: Text(provider.takeNotice() ??
            (_isEditing
                ? 'Produto "${product.name}" atualizado.'
                : 'Produto "${product.name}" cadastrado!')),
      ));
      navigator.pop();
    } else {
      messenger.showSnackBar(SnackBar(
        backgroundColor: errorColor,
        content: Text(provider.error ?? 'Não foi possível salvar o produto.'),
      ));
    }
  }

  Widget _thumb({
    required Widget child,
    required VoidCallback onRemove,
  }) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 90, height: 90, child: child),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: InkWell(
            onTap: _saving ? null : onRemove,
            child: const CircleAvatar(
              radius: 12,
              backgroundColor: Colors.black54,
              child: Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _broken() => Container(
        color: Colors.grey.shade200,
        child: const Icon(Icons.broken_image_outlined),
      );

  @override
  Widget build(BuildContext context) {
    final totalExtras = _existingExtras.length + _extras.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar produto' : 'Novo produto'),
      ),
      body: AbsorbPointer(
        absorbing: _saving,
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Loja: ${widget.store.name}',
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              ImagePickerField(
                label: 'Imagem de capa *',
                file: _cover,
                existingUrl: widget.product?.imageUrl,
                errorText: _coverError ? 'A imagem de capa é obrigatória' : null,
                enabled: !_saving,
                onChanged: (f) => setState(() {
                  _cover = f;
                  if (f != null) _coverError = false;
                }),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Nome do produto',
                  prefixIcon: Icon(Icons.shopping_bag_outlined),
                ),
                validator: (s) => v.minLength(s, 2, 'Nome'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (c) => setState(() => _category = c),
                validator: (c) => c == null ? 'Escolha uma categoria' : null,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Preço',
                        prefixText: 'R\$ ',
                      ),
                      inputFormatters: priceInputFormatters,
                      validator: v.price,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _originalController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Preço original',
                        helperText: 'Opcional (promoção)',
                        prefixText: 'R\$ ',
                      ),
                      inputFormatters: priceInputFormatters,
                      validator: _validateOriginal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 2000,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  alignLabelWithHint: true,
                ),
                validator: (s) => v.minLength(s, 10, 'Descrição'),
              ),
              const SizedBox(height: 20),
              Text(
                'Imagens da descrição (opcional, até $_maxExtra) - $totalExtras/$_maxExtra',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final url in _existingExtras)
                    _thumb(
                      onRemove: () =>
                          setState(() => _existingExtras.remove(url)),
                      child: appImage(
                        url,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) =>
                            progress == null
                                ? child
                                : const Center(
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2)),
                        errorBuilder: (context, e, s) => _broken(),
                      ),
                    ),
                  for (final file in _extras)
                    _thumb(
                      onRemove: () => setState(() => _extras.remove(file)),
                      child: FutureBuilder(
                        key: ValueKey(file.path),
                        future: file.readAsBytes(),
                        builder: (context, snap) => snap.hasData
                            ? Image.memory(snap.data!, fit: BoxFit.cover)
                            : (snap.hasError
                                ? _broken()
                                : const Center(
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))),
                      ),
                    ),
                  if (totalExtras < _maxExtra)
                    InkWell(
                      onTap: _saving ? null : _addExtra,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade400),
                        ),
                        child: const Icon(Icons.add_a_photo_outlined),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_isEditing ? Icons.save_outlined : Icons.add),
            label: Text(_saving
                ? 'Salvando...'
                : (_isEditing ? 'Salvar alterações' : 'Cadastrar produto')),
          ),
        ),
      ),
    );
  }
}
