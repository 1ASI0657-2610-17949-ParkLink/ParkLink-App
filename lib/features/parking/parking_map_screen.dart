import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../widgets/async_state.dart';
import 'parking_detail_screen.dart';

class ParkingMapScreen extends ConsumerStatefulWidget {
  const ParkingMapScreen({super.key});

  @override
  ConsumerState<ParkingMapScreen> createState() => _ParkingMapScreenState();
}

class _ParkingMapScreenState extends ConsumerState<ParkingMapScreen> {
  static const _limaCenter = LatLng(-12.0464, -77.0428);

  late Future<List<ParkingSpace>> _future;
  GoogleMapController? _mapController;
  double? _maxPrice;
  double? _maxDistance = 8;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<ParkingSpace>> _load() {
    final query = <String, dynamic>{
      'lat': -12.0464,
      'lng': -77.0428,
      'maxDistance': _maxDistance,
      if (_maxPrice != null) 'maxPrice': _maxPrice,
    };
    return ref.read(apiClientProvider).get('/parking-spaces/search', (value) {
      return (value as List<dynamic>)
          .map((item) => ParkingSpace.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
    }, query: query);
  }

  void _refresh() => setState(() => _future = _load());

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ParkingSpace>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: LoadingState(label: 'Buscando espacios disponibles'),
          );
        }
        if (snapshot.hasError) {
          return ErrorState(
            message: ref.read(apiClientProvider).errorMessage(snapshot.error!),
            onRetry: _refresh,
          );
        }
        final spaces = snapshot.data ?? const [];
        if (spaces.isEmpty) {
          return EmptyState(
            title: 'Sin espacios disponibles',
            message: 'Ajusta filtros o intenta nuevamente.',
            action: FilledButton(
              onPressed: _refresh,
              child: const Text('Actualizar'),
            ),
          );
        }
        return Column(
          children: [
            _Filters(
              maxDistance: _maxDistance,
              maxPrice: _maxPrice,
              onChanged: (distance, price) {
                _maxDistance = distance;
                _maxPrice = price;
                _refresh();
              },
            ),
            Expanded(
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: _initialCameraPosition(spaces),
                    markers: _markersFor(spaces),
                    myLocationButtonEnabled: false,
                    mapToolbarEnabled: false,
                    zoomControlsEnabled: false,
                    compassEnabled: true,
                    onMapCreated: (controller) {
                      _mapController = controller;
                      _fitMapToSpaces(spaces);
                    },
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 16,
                    child: SizedBox(
                      height: 150,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: spaces.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) => _SpaceCard(
                          space: spaces[index],
                          onTap: () => _openDetail(spaces[index]),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _openDetail(ParkingSpace space) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ParkingDetailScreen(space: space)),
    );
  }

  CameraPosition _initialCameraPosition(List<ParkingSpace> spaces) {
    if (spaces.isEmpty) {
      return const CameraPosition(target: _limaCenter, zoom: 13);
    }

    final first = spaces.first;
    return CameraPosition(
      target: LatLng(first.latitude, first.longitude),
      zoom: spaces.length == 1 ? 16 : 13,
    );
  }

  Set<Marker> _markersFor(List<ParkingSpace> spaces) {
    return spaces
        .where((space) => _isValidCoordinate(space.latitude, space.longitude))
        .map(
          (space) => Marker(
            markerId: MarkerId(space.id),
            position: LatLng(space.latitude, space.longitude),
            infoWindow: InfoWindow(
              title: space.name,
              snippet: NumberFormat.currency(
                locale: 'es_PE',
                symbol: 'S/ ',
              ).format(space.pricePerHour),
              onTap: () => _openDetail(space),
            ),
            onTap: () => _openDetail(space),
          ),
        )
        .toSet();
  }

  Future<void> _fitMapToSpaces(List<ParkingSpace> spaces) async {
    final controller = _mapController;
    if (controller == null) return;

    final validSpaces = spaces
        .where((space) => _isValidCoordinate(space.latitude, space.longitude))
        .toList(growable: false);
    if (validSpaces.isEmpty) return;

    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    final bounds = _boundsFor(validSpaces);
    final boundsAreTiny =
        (bounds.northeast.latitude - bounds.southwest.latitude).abs() <
            0.0001 &&
        (bounds.northeast.longitude - bounds.southwest.longitude).abs() <
            0.0001;

    if (validSpaces.length == 1 || boundsAreTiny) {
      final space = validSpaces.first;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(space.latitude, space.longitude), 16),
      );
      return;
    }

    await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 72));
  }

  LatLngBounds _boundsFor(List<ParkingSpace> spaces) {
    var south = spaces.first.latitude;
    var north = spaces.first.latitude;
    var west = spaces.first.longitude;
    var east = spaces.first.longitude;

    for (final space in spaces.skip(1)) {
      if (space.latitude < south) south = space.latitude;
      if (space.latitude > north) north = space.latitude;
      if (space.longitude < west) west = space.longitude;
      if (space.longitude > east) east = space.longitude;
    }

    return LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
  }

  bool _isValidCoordinate(double latitude, double longitude) {
    return latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.maxDistance,
    required this.maxPrice,
    required this.onChanged,
  });

  final double? maxDistance;
  final double? maxPrice;
  final void Function(double? distance, double? price) onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<double>(
              initialValue: maxDistance,
              decoration: const InputDecoration(labelText: 'Distancia'),
              items: const [5, 8, 12, 20]
                  .map(
                    (value) => DropdownMenuItem(
                      value: value.toDouble(),
                      child: Text('$value km'),
                    ),
                  )
                  .toList(),
              onChanged: (value) => onChanged(value, maxPrice),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<double?>(
              initialValue: maxPrice,
              decoration: const InputDecoration(labelText: 'Precio máx.'),
              items: const [
                DropdownMenuItem<double?>(child: Text('Todos')),
                DropdownMenuItem(value: 8, child: Text('S/ 8')),
                DropdownMenuItem(value: 15, child: Text('S/ 15')),
                DropdownMenuItem(value: 25, child: Text('S/ 25')),
              ],
              onChanged: (value) => onChanged(maxDistance, value),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpaceCard extends StatelessWidget {
  const _SpaceCard({required this.space, required this.onTap});

  final ParkingSpace space;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  space.name,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  space.address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Text(
                  NumberFormat.currency(
                    locale: 'es_PE',
                    symbol: 'S/ ',
                  ).format(space.pricePerHour),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
