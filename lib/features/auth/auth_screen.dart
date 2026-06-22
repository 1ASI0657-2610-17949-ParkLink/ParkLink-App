import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isRegister = false;
  bool _isOwner = false;
  final _name = TextEditingController(text: 'Driver ParkLink');
  final _email = TextEditingController(text: 'driver01@parklink.test');
  final _password = TextEditingController(text: 'ParkLink2026!');
  final _phone = TextEditingController(text: '970000000');
  final _plate = TextEditingController(text: 'PKL-123');
  final _ownerType = TextEditingController(text: 'Particular');
  final _bank = TextEditingController(text: 'BCP 191-000000');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _plate.dispose();
    _ownerType.dispose();
    _bank.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.local_parking_rounded,
                          size: 52,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'ParkLink',
                          style: Theme.of(context).textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          _isRegister
                              ? 'Crea tu cuenta móvil'
                              : 'Ingresa para reservar estacionamientos',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Login')),
                            ButtonSegment(value: true, label: Text('Registro')),
                          ],
                          selected: {_isRegister},
                          onSelectionChanged: (value) =>
                              setState(() => _isRegister = value.first),
                        ),
                        if (_isRegister) ...[
                          const SizedBox(height: 12),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(
                                value: false,
                                label: Text('Conductor'),
                              ),
                              ButtonSegment(
                                value: true,
                                label: Text('Propietario'),
                              ),
                            ],
                            selected: {_isOwner},
                            onSelectionChanged: (value) =>
                                setState(() => _isOwner = value.first),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (_isRegister)
                          _field(_name, 'Nombre completo', Icons.person),
                        _field(
                          _email,
                          'Email',
                          Icons.email,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        _field(
                          _password,
                          'Contraseña',
                          Icons.lock,
                          obscureText: true,
                        ),
                        if (_isRegister) ...[
                          _field(
                            _phone,
                            'Teléfono',
                            Icons.phone,
                            keyboardType: TextInputType.phone,
                          ),
                          if (_isOwner)
                            _field(
                              _ownerType,
                              'Tipo de propietario',
                              Icons.home_work,
                            ),
                          if (_isOwner)
                            _field(
                              _bank,
                              'Cuenta bancaria',
                              Icons.account_balance,
                            ),
                          if (!_isOwner)
                            _field(_plate, 'Placa', Icons.directions_car),
                        ],
                        if (auth.errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            auth.errorMessage!,
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: auth.isLoading ? null : _submit,
                          icon: auth.isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.arrow_forward),
                          label: Text(
                            _isRegister ? 'Crear cuenta' : 'Iniciar sesión',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool obscureText = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: (value) =>
            value == null || value.trim().isEmpty ? 'Campo requerido' : null,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authControllerProvider);
    try {
      if (!_isRegister) {
        await auth.login(_email.text.trim(), _password.text);
      } else if (_isOwner) {
        await auth.registerOwner(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          phone: _phone.text.trim(),
          ownerType: _ownerType.text.trim(),
          bankAccount: _bank.text.trim(),
        );
      } else {
        await auth.registerDriver(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          phone: _phone.text.trim(),
          plateNumber: _plate.text.trim(),
        );
      }
    } catch (_) {
      // The controller exposes the error message.
    }
  }
}
