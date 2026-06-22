import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../payment/payment_screen.dart';

class ReservationFormScreen extends ConsumerStatefulWidget {
  const ReservationFormScreen({super.key, required this.space});

  final ParkingSpace space;

  @override
  ConsumerState<ReservationFormScreen> createState() =>
      _ReservationFormScreenState();
}

class _ReservationFormScreenState extends ConsumerState<ReservationFormScreen> {
  late DateTime _start;
  late DateTime _end;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _start = _initialStartTime();
    _end = _initialEndTime(_start);
  }

  double get _total =>
      (_end.difference(_start).inMinutes / 60) * widget.space.pricePerHour;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ');
    return Scaffold(
      appBar: AppBar(title: const Text('Crear reserva')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              title: Text(widget.space.name),
              subtitle: Text(widget.space.address),
              trailing: Text(currency.format(widget.space.pricePerHour)),
            ),
          ),
          const SizedBox(height: 16),
          _DateTile(
            title: 'Inicio',
            value: _start,
            onTap: () => _pickStart(context),
          ),
          _DateTile(title: 'Fin', value: _end, onTap: () => _pickEnd(context)),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments),
              title: const Text('Total estimado'),
              trailing: Text(
                currency.format(_total),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(
          onPressed: _isSubmitting ? null : _submit,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: const Text('Crear reserva y pagar'),
        ),
      ),
    );
  }

  Future<void> _pickStart(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      initialDate: _start,
    );
    if (picked == null) return;
    if (!context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    if (time == null) return;
    setState(() {
      _start = DateTime(
        picked.year,
        picked.month,
        picked.day,
        time.hour,
        time.minute,
      );
      if (!_end.isAfter(_start)) _end = _start.add(const Duration(hours: 1));
    });
  }

  Future<void> _pickEnd(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      firstDate: _start,
      lastDate: _start.add(const Duration(days: 30)),
      initialDate: _end,
    );
    if (picked == null) return;
    if (!context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_end),
    );
    if (time == null) return;
    setState(
      () => _end = DateTime(
        picked.year,
        picked.month,
        picked.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_end.isAfter(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La hora de fin debe ser posterior al inicio'),
        ),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final reservation = await ref.read(apiClientProvider).post(
        '/reservations',
        {
          'parkingSpaceId': widget.space.id,
          'startTime': _start.toUtc().toIso8601String(),
          'endTime': _end.toUtc().toIso8601String(),
        },
        (value) => Reservation.fromJson(value as Map<String, dynamic>),
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentScreen(reservation: reservation),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref
                .read(apiClientProvider)
                .errorMessage(error, 'No pudimos crear la reserva'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  DateTime _initialStartTime() {
    final now = DateTime.now();
    final opening = _timeOnDate(now, widget.space.openingTime);
    final candidate = now.add(const Duration(hours: 1));
    final start = candidate.isBefore(opening) ? opening : candidate;
    return DateTime(
      start.year,
      start.month,
      start.day,
      start.hour,
      start.minute,
    );
  }

  DateTime _initialEndTime(DateTime start) {
    final closing = _timeOnDate(start, widget.space.closingTime);
    final candidate = start.add(const Duration(hours: 2));
    if (candidate.isBefore(closing) || candidate.isAtSameMomentAs(closing)) {
      return candidate;
    }
    return start.add(const Duration(hours: 1));
  }

  DateTime _timeOnDate(DateTime date, String hhmm) {
    final parts = hhmm.split(':');
    final hour = int.tryParse(parts.first) ?? 8;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.title,
    required this.value,
    required this.onTap,
  });

  final String title;
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.schedule),
        title: Text(title),
        subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(value)),
        trailing: const Icon(Icons.edit),
        onTap: onTap,
      ),
    );
  }
}
