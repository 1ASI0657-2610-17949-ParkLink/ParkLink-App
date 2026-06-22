import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../widgets/async_state.dart';
import '../payment/payment_screen.dart';

class ReservationsScreen extends ConsumerStatefulWidget {
  const ReservationsScreen({super.key, this.ownerMode = false});

  final bool ownerMode;

  @override
  ConsumerState<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends ConsumerState<ReservationsScreen> {
  late Future<List<Reservation>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Reservation>> _load() {
    return ref.read(apiClientProvider).get('/reservations/my', (value) {
      return (value as List<dynamic>)
          .map((item) => Reservation.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
    });
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Reservation>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: LoadingState(label: 'Cargando reservas'),
          );
        }
        if (snapshot.hasError) {
          return ErrorState(
            message: ref.read(apiClientProvider).errorMessage(snapshot.error!),
            onRetry: _refresh,
          );
        }
        final reservations = snapshot.data ?? const [];
        if (reservations.isEmpty) {
          return EmptyState(
            title: widget.ownerMode ? 'Sin reservas recibidas' : 'Sin reservas',
            message: 'Cuando existan reservas aparecerán aquí.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: reservations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _ReservationCard(
              reservation: reservations[index],
              onChanged: _refresh,
            ),
          ),
        );
      },
    );
  }
}

class _ReservationCard extends ConsumerWidget {
  const _ReservationCard({required this.reservation, required this.onChanged});

  final Reservation reservation;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    reservation.reservationCode,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text(reservation.status)),
              ],
            ),
            Text(
              '${DateFormat('dd/MM HH:mm').format(reservation.startTime)} → ${DateFormat('HH:mm').format(reservation.endTime)}',
            ),
            Text(currency.format(reservation.totalPrice)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (reservation.status == 'PENDING_PAYMENT')
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaymentScreen(reservation: reservation),
                      ),
                    ),
                    icon: const Icon(Icons.payments),
                    label: const Text('Pagar'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _cancel(context, ref),
                  icon: const Icon(Icons.cancel),
                  label: const Text('Cancelar'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _extend(context, ref),
                  icon: const Icon(Icons.more_time),
                  label: const Text('Extender'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(apiClientProvider).patch(
        '/reservations/${reservation.id}/cancel',
        {'reason': 'Cancelación desde app Flutter'},
        (value) => value,
      );
      onChanged();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.read(apiClientProvider).errorMessage(error)),
        ),
      );
    }
  }

  Future<void> _extend(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(apiClientProvider)
          .patch('/reservations/${reservation.id}/extend', {
            'newEndTime': reservation.endTime
                .add(const Duration(hours: 1))
                .toUtc()
                .toIso8601String(),
          }, (value) => value);
      onChanged();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.read(apiClientProvider).errorMessage(error)),
        ),
      );
    }
  }
}
