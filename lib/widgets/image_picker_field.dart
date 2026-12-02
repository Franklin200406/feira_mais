import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/storage_service.dart';
import '../utils/app_image.dart';
import '../utils/firebase_errors.dart';

/// Campo de imagem: galeria ou câmera, com preview e botão de remover.
///
/// Mostra [file] (recém-escolhida) ou, na falta dela, [existingUrl].
class ImagePickerField extends StatefulWidget {
  const ImagePickerField({
    super.key,
    required this.label,
    required this.file,
    required this.onChanged,
    this.existingUrl,
    this.onRemoveExisting,
    this.height = 160,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final XFile? file;
  final String? existingUrl;
  final ValueChanged<XFile?> onChanged;

  /// Chamado ao remover a imagem já salva (se nulo, não permite remover).
  final VoidCallback? onRemoveExisting;
  final double height;
  final String? errorText;
  final bool enabled;

  @override
  State<ImagePickerField> createState() => _ImagePickerFieldState();
}

class _ImagePickerFieldState extends State<ImagePickerField> {
  final StorageService _storage = StorageService();
  bool _picking = false;

  Future<void> _pick(ImageSource source) async {
    setState(() => _picking = true);
    try {
      final picked = await _storage.pick(source);
      if (picked != null) widget.onChanged(picked);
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
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _showOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar foto'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasExisting => (widget.existingUrl ?? '').isNotEmpty;
  bool get _hasImage => widget.file != null || _hasExisting;

  void _remove() {
    if (widget.file != null) {
      widget.onChanged(null);
    } else {
      widget.onRemoveExisting?.call();
    }
  }

  Widget _placeholder(BuildContext context, {IconData? icon, String? text}) {
    return Container(
      color: Colors.grey.shade100,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? Icons.add_a_photo_outlined,
              size: 36, color: Colors.grey.shade600),
          const SizedBox(height: 6),
          Text(
            text ?? 'Toque para adicionar',
            style: TextStyle(color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _preview(BuildContext context) {
    final file = widget.file;
    if (file != null) {
      return FutureBuilder(
        key: ValueKey(file.path),
        future: file.readAsBytes(),
        builder: (context, snap) {
          if (snap.hasData) {
            return Image.memory(snap.data!, fit: BoxFit.cover);
          }
          if (snap.hasError) {
            return _placeholder(context,
                icon: Icons.broken_image_outlined,
                text: 'Não foi possível exibir a imagem');
          }
          return const Center(child: CircularProgressIndicator());
        },
      );
    }
    if (_hasExisting) {
      return appImage(
        widget.existingUrl!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(child: CircularProgressIndicator());
        },
        errorBuilder: (context, error, stack) => _placeholder(
          context,
          icon: Icons.broken_image_outlined,
          text: 'Não foi possível carregar a imagem',
        ),
      );
    }
    return _placeholder(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canTap = widget.enabled && !_picking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: canTap ? _showOptions : null,
          child: Container(
            height: widget.height,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.errorText != null
                    ? scheme.error
                    : scheme.outlineVariant,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _preview(context),
                  if (_picking)
                    Container(
                      color: Colors.black26,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(widget.errorText!,
                style: TextStyle(color: scheme.error, fontSize: 12)),
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            TextButton.icon(
              onPressed: canTap ? _showOptions : null,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(_hasImage ? 'Trocar' : 'Adicionar'),
            ),
            if (widget.file != null ||
                (_hasExisting && widget.onRemoveExisting != null))
              TextButton.icon(
                onPressed: widget.enabled ? _remove : null,
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Remover'),
              ),
          ],
        ),
      ],
    );
  }
}
