import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../widgets/async_state.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late Future<List<ParkNotification>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<ParkNotification>> _load() {
    return ref.read(apiClientProvider).get('/notifications', (value) {
      return (value as List<dynamic>)
          .map(
            (item) => ParkNotification.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false);
    });
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ParkNotification>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: LoadingState(label: 'Cargando notificaciones'),
          );
        }
        if (snapshot.hasError) {
          return ErrorState(
            message: ref.read(apiClientProvider).errorMessage(snapshot.error!),
            onRetry: _refresh,
          );
        }
        final notifications = snapshot.data ?? const [];
        if (notifications.isEmpty) {
          return const EmptyState(
            title: 'Sin notificaciones',
            message: 'Las alertas de reservas y pagos aparecerán aquí.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: notifications.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final notification = notifications[index];
            return Card(
              child: ListTile(
                leading: Icon(
                  notification.isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                ),
                title: Text(notification.title),
                subtitle: Text(notification.message),
                trailing: notification.isRead
                    ? null
                    : TextButton(
                        onPressed: () => _markAsRead(notification.id),
                        child: const Text('Leída'),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _markAsRead(String id) async {
    await ref
        .read(apiClientProvider)
        .patch('/notifications/$id/read', null, (value) => value);
    _refresh();
  }
}
