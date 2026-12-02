import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/seed_service.dart';
import '../utils/firebase_errors.dart';
import '../utils/validators.dart' as v;
import '../widgets/auth_text_field.dart';
import 'seller_central_screen.dart';

/// Confirma e executa o logout, voltando ao AuthGate.
Future<void> confirmLogout(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final navigator = Navigator.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sair da conta'),
      content: const Text('Tem certeza de que deseja sair?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Sair'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  navigator.popUntil((route) => route.isFirst);
  await auth.logout();
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  // Depois da 1ª tentativa de envio, os erros somem assim que o campo é
  // corrigido.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _editing = false;
  bool _seeding = false;

  Future<void> _seed({required bool clear}) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _seeding = true);
    try {
      final n = clear ? await SeedService.clear() : await SeedService.run();
      messenger.showSnackBar(SnackBar(
        content: Text(clear
            ? '$n documentos de exemplo removidos'
            : '$n documentos de exemplo gravados'),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(translateError(e))));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  void _fill() {
    final profile = context.read<AuthProvider>().profile;
    _nameCtrl.text = profile?.name ?? '';
    _phoneCtrl.text = profile?.phone ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await auth.updateProfile(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _editing = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso')),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Não foi possível salvar')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final name = profile?.name ?? '';
    final phone = profile?.phone ?? '';
    final email = profile?.email ?? auth.user?.email ?? '';
    final scheme = Theme.of(context).colorScheme;
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : (email.isNotEmpty ? email[0].toUpperCase() : '?');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu perfil'),
        actions: [
          if (!_editing)
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                _fill();
                setState(() => _editing = true);
              },
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: scheme.primary,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 38,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_editing)
                Form(
                  key: _formKey,
                  autovalidateMode: _autovalidate,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthTextField(
                        controller: _nameCtrl,
                        label: 'Nome',
                        icon: Icons.person_outline,
                        validator: (s) => v.minLength(s, 3, 'Nome'),
                        enabled: !auth.isLoading,
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        controller: _phoneCtrl,
                        label: 'Telefone (com DDD)',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        onSubmitted: auth.isLoading ? null : _save,
                        validator: v.phone,
                        enabled: !auth.isLoading,
                      ),
                      const SizedBox(height: 24),
                      AuthSubmitButton(
                        label: 'Salvar alterações',
                        loading: auth.isLoading,
                        onPressed: _save,
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: auth.isLoading
                            ? null
                            : () => setState(() => _editing = false),
                        child: const Text('Cancelar'),
                      ),
                    ],
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: const Text('Nome'),
                        subtitle: Text(name.isEmpty ? '—' : name),
                      ),
                      ListTile(
                        leading: const Icon(Icons.mail_outline),
                        title: const Text('E-mail'),
                        subtitle: Text(email.isEmpty ? '—' : email),
                      ),
                      ListTile(
                        leading: const Icon(Icons.phone_outlined),
                        title: const Text('Telefone'),
                        subtitle: Text(phone.isEmpty ? '—' : phone),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SellerCentralScreen(),
                  ),
                ),
                icon: const Icon(Icons.store_outlined),
                label: const Text('Central do Vendedor'),
              ),
              const SizedBox(height: 24),
              Text('Dados de demonstração',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _seeding ? null : () => _seed(clear: false),
                icon: _seeding
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.cloud_upload_outlined),
                label: const Text('Popular dados de exemplo'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _seeding ? null : () => _seed(clear: true),
                child: const Text('Remover dados de exemplo'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.error,
                  side: BorderSide(color: scheme.error),
                ),
                onPressed: () => confirmLogout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Sair'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
