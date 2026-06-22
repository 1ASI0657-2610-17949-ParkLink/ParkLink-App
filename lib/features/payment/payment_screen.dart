import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.reservation});

  final Reservation reservation;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _isSubmitting = false;
  Payment? _payment;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ');
    return Scaffold(
      appBar: AppBar(title: const Text('Pago simulado')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long),
              title: Text(widget.reservation.reservationCode),
              subtitle: const Text('Reserva pendiente de pago'),
              trailing: Text(currency.format(widget.reservation.totalPrice)),
            ),
          ),
          const SizedBox(height: 16),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Número de tarjeta',
              prefixIcon: Icon(Icons.credit_card),
            ),
            controller: null,
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Titular',
              prefixIcon: Icon(Icons.person),
            ),
            controller: null,
          ),
          const SizedBox(height: 20),
          if (_payment != null) _Result(payment: _payment!),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isSubmitting ? null : () => _pay('REJECTED'),
                child: const Text('Rechazar'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _isSubmitting ? null : () => _pay('APPROVED'),
                child: Text(
                  'Pagar ${currency.format(widget.reservation.totalPrice)}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pay(String result) async {
    setState(() => _isSubmitting = true);
    try {
      final payment = await ref.read(apiClientProvider).post('/payments', {
        'reservationId': widget.reservation.id,
        'amount': widget.reservation.totalPrice,
        'paymentMethod': 'mock-card',
        'forceResult': result,
        'idempotencyKey': 'mobile-${widget.reservation.id}-$result',
      }, (value) => Payment.fromJson(value as Map<String, dynamic>));
      setState(() => _payment = payment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            payment.status == 'APPROVED' ? 'Pago aprobado' : 'Pago rechazado',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(apiClientProvider).errorMessage(error, 'No pudimos pagar'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context) {
    final approved = payment.status == 'APPROVED';
    return Card(
      color: approved
          ? Theme.of(context).colorScheme.primaryContainer
          : Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: Icon(approved ? Icons.check_circle : Icons.cancel),
        title: Text(approved ? 'Reserva confirmada' : 'Pago rechazado'),
        subtitle: Text('Recibo: ${payment.receiptCode}'),
      ),
    );
  }
}
