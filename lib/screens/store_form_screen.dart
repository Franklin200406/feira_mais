import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/store.dart';
import '../providers/auth_provider.dart';
import '../providers/store_provider.dart';
import '../utils/categories.dart';
import '../utils/validators.dart' as v;
import '../widgets/image_picker_field.dart';

/// Criar ou editar uma loja (também é o "perfil da loja").
class StoreFormScreen extends StatefulWidget {
  const StoreFormScreen({super.key, this.store});

  /// Loja a editar; nulo quando é uma loja nova.
  final Store? store;

  @override
  State<StoreFormScreen> createState() => _StoreFormScreenState();
}

class _StoreFormScreenState extends State<StoreFormScreen> {
  final _formKey = GlobalKey<FormState>();
  // Depois da 1ª tentativa de envio, os erros somem assim que o campo é
  // corrigido.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _sloganController = TextEditingController();
  final _phoneController = TextEditingController();

  static const List<Color> brandColors = [
    Color(0xFFF57C00),
    Color(0xFF673AB7),
    Color(0xFFD32F2F),
    Color(0xFF1565C0),
    Color(0xFF2E7D32),
    Color(0xFF00838F),
    Color(0xFFC2185B),
    Color(0xFF212121),
  ];

  String? _segment;
  Color _color = brandColors.first;
  XFile? _image;
  bool _removeExistingImage = false;
  bool _saving = false;

  bool get _isEditing => widget.store != null;

  List<String> get _segments {
    final current = widget.store?.segment;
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
    final store = widget.store;
    if (store != null) {
      _nameController.text = store.name;
      _addressController.text = store.address;
      _sloganController.text = store.slogan;
      _phoneController.text = store.phone;
      _segment = store.segment.isEmpty ? null : store.segment;
      _color = store.color;
    } else {
      _phoneController.text =
          context.read<AuthProvider>().profile?.phone ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _sloganController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    final provider = context.read<StoreProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    final base = widget.store;
    final store = Store(
      id: base?.id ?? '',
      ownerId: base?.ownerId ?? '',
      name: _nameController.text.trim(),
      segment: _segment!,
      address: _addressController.text.trim(),
      slogan: _sloganController.text.trim(),
      phone: _phoneController.text.trim(),
      imageUrl: (_removeExistingImage && _image == null)
          ? ''
          : (base?.imageUrl ?? ''),
      color: _color,
      salesRank: base?.salesRank,
      quarterlyOrders: base?.quarterlyOrders,
    );

    final ok = _isEditing
        ? await provider.update(store, image: _image)
        : await provider.create(store, image: _image);

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      messenger.showSnackBar(SnackBar(
        content: Text(provider.takeNotice() ??
            (_isEditing
                ? 'Loja "${store.name}" atualizada.'
                : 'Loja "${store.name}" criada com sucesso!')),
      ));
      navigator.pop();
    } else {
      messenger.showSnackBar(SnackBar(
        backgroundColor: Theme.of(context).colorScheme.error,
        content: Text(provider.error ?? 'Não foi possível salvar a loja.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Editar loja' : 'Nova loja')),
      body: AbsorbPointer(
        absorbing: _saving,
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!_isEditing)
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.storefront_outlined, size: 36),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Crie sua loja no Feira + e venda para clientes de '
                          'Feira de Santana e região.',
                        ),
                      ),
                    ],
                  ),
                ),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Nome da loja',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: (s) => v.minLength(s, 2, 'Nome da loja'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _segment,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Segmento',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _segments
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (s) => setState(() => _segment = s),
                validator: (s) => s == null ? 'Escolha um segmento' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Endereço',
                  hintText: 'Rua, número – bairro',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (s) => v.required(s, 'Endereço'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _sloganController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Slogan',
                  hintText: 'Ex.: Os melhores preços do centro',
                  prefixIcon: Icon(Icons.chat_bubble_outline),
                ),
                validator: (s) => v.required(s, 'Slogan'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Telefone / WhatsApp',
                  hintText: '(75) 99999-9999',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: v.phone,
              ),
              const SizedBox(height: 20),
              ImagePickerField(
                label: 'Foto da fachada (opcional)',
                file: _image,
                existingUrl: _removeExistingImage ? null : widget.store?.imageUrl,
                enabled: !_saving,
                onChanged: (f) => setState(() {
                  _image = f;
                  if (f != null) _removeExistingImage = false;
                }),
                onRemoveExisting: () =>
                    setState(() => _removeExistingImage = true),
              ),
              const SizedBox(height: 16),
              const Text('Cor da loja',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final color in [
                    ...brandColors,
                    if (!brandColors.any(
                        (c) => c.toARGB32() == _color.toARGB32()))
                      _color,
                  ])
                    Semantics(
                      button: true,
                      label: 'Escolher cor',
                      child: GestureDetector(
                        onTap: () => setState(() => _color = color),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color.toARGB32() == _color.toARGB32()
                                  ? scheme.onSurface
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: color.toARGB32() == _color.toARGB32()
                              ? const Icon(Icons.check, color: Colors.white)
                              : null,
                        ),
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
                : Icon(_isEditing ? Icons.save_outlined : Icons.add_business),
            label: Text(_saving
                ? 'Salvando...'
                : (_isEditing ? 'Salvar alterações' : 'Criar loja')),
          ),
        ),
      ),
    );
  }
}
