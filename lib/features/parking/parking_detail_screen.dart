import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../reservation/reservation_form_screen.dart';

class ParkingDetailScreen extends StatelessWidget {
  const ParkingDetailScreen({super.key, required this.space});

  final ParkingSpace space;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ');
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del espacio')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: space.photos.isEmpty
                ? Container(
                    height: 180,
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: const Icon(Icons.local_parking_rounded, size: 80),
                  )
                : CachedNetworkImage(
                    imageUrl: space.photos.first,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
          ),
          const SizedBox(height: 20),
          Text(space.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(space.address),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text(currency.format(space.pricePerHour))),
              Chip(label: Text('${space.openingTime} - ${space.closingTime}')),
              Chip(label: Text(space.status)),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Referencia'),
              subtitle: Text(
                space.reference.isEmpty
                    ? 'Sin referencia adicional'
                    : space.reference,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ReservationFormScreen(space: space),
            ),
          ),
          icon: const Icon(Icons.event_available),
          label: const Text('Reservar espacio'),
        ),
      ),
    );
  }
}
