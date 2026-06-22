import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../widgets/async_state.dart';

class OwnerSpacesScreen extends ConsumerStatefulWidget {
  const OwnerSpacesScreen({super.key});

  @override
  ConsumerState<OwnerSpacesScreen> createState() => _OwnerSpacesScreenState();
}

class _OwnerSpacesScreenState extends ConsumerState<OwnerSpacesScreen> {
  late Future<List<ParkingSpace>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<ParkingSpace>> _load() {
    final owner = ref.read(authControllerProvider).user;
    return ref.read(apiClientProvider).get('/parking-spaces', (value) {
      return (value as List<dynamic>)
          .map((item) => ParkingSpace.fromJson(item as Map<String, dynamic>))
          .where(
            (space) =>
                owner?.role == UserRole.admin || space.ownerId == owner?.id,
          )
          .toList(growable: false);
    });
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<ParkingSpace>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: LoadingState(label: 'Cargando espacios'),
            );
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: ref
                  .read(apiClientProvider)
                  .errorMessage(snapshot.error!),
              onRetry: _refresh,
            );
          }
          final spaces = snapshot.data ?? const [];
          if (spaces.isEmpty) {
            return EmptyState(
              title: 'Sin espacios publicados',
              message: 'Crea tu primer estacionamiento.',
              action: FilledButton(
                onPressed: _openCreate,
                child: const Text('Nuevo espacio'),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: spaces.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) =>
                _OwnerSpaceCard(space: spaces[index], onChanged: _refresh),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
    );
  }

  void _openCreate() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ParkingFormScreen(onSaved: _refresh)),
    );
  }
}

class _OwnerSpaceCard extends ConsumerWidget {
  const _OwnerSpaceCard({required this.space, required this.onChanged});

  final ParkingSpace space;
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
                    space.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text(space.status)),
              ],
            ),
            Text(space.address),
            Text('${currency.format(space.pricePerHour)} / hora'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ParkingFormScreen(space: space, onSaved: onChanged),
                    ),
                  ),
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _status(ref, 'AVAILABLE'),
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Disponible'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _status(ref, 'DISABLED'),
                  icon: const Icon(Icons.block),
                  label: const Text('Pausar'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _delete(context, ref),
                  icon: const Icon(Icons.delete),
                  label: const Text('Eliminar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _status(WidgetRef ref, String status) async {
    await ref.read(apiClientProvider).patch(
      '/parking-spaces/${space.id}/status',
      {'status': status},
      (value) => value,
    );
    onChanged();
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar espacio'),
        content: Text('¿Eliminar ${space.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref
        .read(apiClientProvider)
        .delete('/parking-spaces/${space.id}', (value) => value);
    onChanged();
  }
}

class ParkingFormScreen extends ConsumerStatefulWidget {
  const ParkingFormScreen({super.key, this.space, required this.onSaved});

  final ParkingSpace? space;
  final VoidCallback onSaved;

  @override
  ConsumerState<ParkingFormScreen> createState() => _ParkingFormScreenState();
}

class _ParkingFormScreenState extends ConsumerState<ParkingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.space?.name ?? 'Cochera Miraflores',
  );
  late final _address = TextEditingController(
    text: widget.space?.address ?? 'Av. Arequipa 3000, Lima, Perú',
  );
  late final _reference = TextEditingController(
    text: widget.space?.reference ?? 'Portón negro',
  );
  late final _price = TextEditingController(
    text: (widget.space?.pricePerHour ?? 12).toString(),
  );
  late final _opening = TextEditingController(
    text: widget.space?.openingTime ?? '08:00',
  );
  late final _closing = TextEditingController(
    text: widget.space?.closingTime ?? '22:00',
  );
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.space != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Editar espacio' : 'Nuevo espacio')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _field(_name, 'Nombre', Icons.local_parking),
            _field(_address, 'Dirección', Icons.place),
            _field(_reference, 'Referencia', Icons.info),
            _field(
              _price,
              'Precio por hora',
              Icons.payments,
              keyboardType: TextInputType.number,
            ),
            Row(
              children: [
                Expanded(child: _field(_opening, 'Apertura', Icons.schedule)),
                const SizedBox(width: 12),
                Expanded(child: _field(_closing, 'Cierre', Icons.schedule)),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(isEdit ? 'Guardar cambios' : 'Publicar espacio'),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: (value) =>
            value == null || value.trim().isEmpty ? 'Campo requerido' : null,
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final body = {
      'name': _name.text.trim(),
      'address': _address.text.trim(),
      'reference': _reference.text.trim(),
      'pricePerHour': double.tryParse(_price.text) ?? 0,
      'openingTime': _opening.text.trim(),
      'closingTime': _closing.text.trim(),
    };
    try {
      if (widget.space == null) {
        await ref
            .read(apiClientProvider)
            .post('/parking-spaces', body, (value) => value);
      } else {
        await ref
            .read(apiClientProvider)
            .patch(
              '/parking-spaces/${widget.space!.id}',
              body,
              (value) => value,
            );
      }
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.read(apiClientProvider).errorMessage(error)),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
