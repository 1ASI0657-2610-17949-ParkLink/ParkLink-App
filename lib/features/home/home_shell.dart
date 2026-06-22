import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../notification/notifications_screen.dart';
import '../parking/owner_spaces_screen.dart';
import '../parking/parking_map_screen.dart';
import '../reservation/reservations_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.user});

  final PublicUser user;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final owner =
        widget.user.role == UserRole.owner ||
        widget.user.role == UserRole.admin;
    final destinations = owner ? _ownerDestinations : _driverDestinations;
    final pages = owner
        ? const [
            OwnerDashboard(),
            OwnerSpacesScreen(),
            ReservationsScreen(ownerMode: true),
            NotificationsScreen(),
          ]
        : const [
            ParkingMapScreen(),
            ReservationsScreen(),
            NotificationsScreen(),
          ];
    final selected = _index.clamp(0, pages.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(destinations[selected].label),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => ref.read(authControllerProvider).logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: NavigationDrawer(
        selectedIndex: selected,
        onDestinationSelected: (value) {
          setState(() => _index = value);
          Navigator.of(context).pop();
        },
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(widget.user.fullName),
            accountEmail: Text(widget.user.email),
            currentAccountPicture: CircleAvatar(
              child: Text(widget.user.fullName.substring(0, 1).toUpperCase()),
            ),
          ),
          for (final destination in destinations)
            NavigationDrawerDestination(
              icon: Icon(destination.icon),
              label: Text(destination.label),
            ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          for (final destination in destinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              label: destination.label,
            ),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _driverDestinations = [
  _Destination('Mapa', Icons.map),
  _Destination('Reservas', Icons.event_available),
  _Destination('Notificaciones', Icons.notifications),
];

const _ownerDestinations = [
  _Destination('Resumen', Icons.dashboard),
  _Destination('Espacios', Icons.local_parking),
  _Destination('Reservas', Icons.event_note),
  _Destination('Notificaciones', Icons.notifications),
];

class OwnerDashboard extends StatelessWidget {
  const OwnerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Panel de propietario',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        const _MetricCard(
          icon: Icons.local_parking,
          title: 'Publica espacios',
          subtitle: 'Administra precios, horarios y disponibilidad.',
        ),
        const _MetricCard(
          icon: Icons.payments,
          title: 'Pagos simulados',
          subtitle: 'Revisa reservas pagadas y recibos.',
        ),
        const _MetricCard(
          icon: Icons.notifications_active,
          title: 'Alertas',
          subtitle: 'Mantente al tanto de reservas y cancelaciones.',
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }
}
