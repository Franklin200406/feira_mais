import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../providers/auth_provider.dart';
import '../services/order_service.dart';
import '../utils/firebase_errors.dart';
import '../utils/formatters.dart';
import '../widgets/state_views.dart';

/// Meus pedidos (Firestore `orders`, filtrado pelo comprador logado).
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _service = OrderService();
  Stream<List<Order>>? _stream;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    final uid = context.read<AuthProvider>().user?.uid;
    setState(() => _stream = uid == null ? null : _service.watchMine(uid));
  }

  Future<void> _cancel(Order order) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar pedido'),
        content: const Text('Tem certeza de que deseja cancelar este pedido?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancelar pedido'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.cancel(order.id);
      messenger.showSnackBar(const SnackBar(content: Text('Pedido cancelado.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(translateError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Meus pedidos',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<List<Order>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(
                message: translateError(snap.error!), onRetry: _listen);
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snap.data!;
          if (orders.isEmpty) {
            return const Center(
              child: EmptyView(
                icon: Icons.receipt_long_outlined,
                title: 'Você ainda não fez pedidos',
                hint: 'Finalize uma compra no carrinho para vê-la aqui.',
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) =>
                _OrderCard(order: orders[i], onCancel: () => _cancel(orders[i])),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onCancel});

  final Order order;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final canceled = order.status == Order.statusCanceled;
    final date = order.createdAt == null
        ? 'Agora'
        : DateFormat("dd/MM/yyyy 'às' HH:mm").format(order.createdAt!);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pedido #${order.id.substring(0, 6).toUpperCase()}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Chip(
                  label: Text(canceled ? 'Cancelado' : 'Recebido'),
                  backgroundColor:
                      canceled ? Colors.grey.shade200 : Colors.green.shade50,
                  labelStyle: TextStyle(
                    color: canceled ? Colors.grey.shade700 : Colors.green.shade800,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text(date, style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 8),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${item.quantity}x ${item.name}',
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    Text(formatPrice(item.subtotal)),
                  ],
                ),
              ),
            const Divider(),
            Row(
              children: [
                Text('Total (${order.itemCount} '
                    '${order.itemCount == 1 ? 'item' : 'itens'})'),
                const Spacer(),
                Text(
                  formatPrice(order.total),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: Colors.deepPurple,
                  ),
                ),
              ],
            ),
            if (order.canCancel)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onCancel,
                  child: const Text('Cancelar pedido'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
