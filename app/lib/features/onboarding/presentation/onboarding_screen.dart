import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController(text: 'Sabor Huamanga (DEMO)');
  final _addressController = TextEditingController(
    text: 'Jr. 28 de Julio 240, Ayacucho',
  );
  String _selectedSegment = 'Restaurante';
  bool _supportsPickup = true;
  bool _supportsDelivery = true;
  String? _nameError;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurar negocio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const StatusBadge(
            label: 'Onboarding gradual · No requiere WhatsApp ni pagos aún',
            icon: Icons.rocket_launch_outlined,
            tone: BadgeTone.info,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameController,
                    onChanged: (_) {
                      if (_nameError != null) {
                        setState(() => _nameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Nombre del negocio',
                      prefixIcon: const Icon(Icons.store_outlined),
                      errorText: _nameError,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSegment,
                    decoration: const InputDecoration(
                      labelText: 'Rubro principal',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Restaurante',
                        child: Text('Restaurante / Comida rápida'),
                      ),
                      DropdownMenuItem(
                        value: 'Repostería',
                        child: Text('Repostería / Pastelería'),
                      ),
                      DropdownMenuItem(
                        value: 'Tienda de ropa',
                        child: Text('Tienda de ropa'),
                      ),
                      DropdownMenuItem(
                        value: 'Florería',
                        child: Text('Florería / Regalos'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedSegment = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección comercial (Ayacucho)',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.payments_outlined),
                    title: Text('Moneda y zona horaria'),
                    subtitle: Text('PEN (Soles) · America/Lima'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Recojo en tienda'),
                    value: _supportsPickup,
                    onChanged: (value) =>
                        setState(() => _supportsPickup = value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Delivery local'),
                    value: _supportsDelivery,
                    onChanged: (value) =>
                        setState(() => _supportsDelivery = value),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      final trimmedName = _nameController.text.trim();
                      if (trimmedName.isEmpty) {
                        setState(
                          () => _nameError = 'Ingresa el nombre de tu negocio.',
                        );
                        return;
                      }
                      ref
                          .read(authSessionProvider.notifier)
                          .updateBusinessName(trimmedName);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Datos iniciales guardados en entorno DEMO.',
                          ),
                        ),
                      );
                      context.go(AppRoutes.dashboard);
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Guardar y continuar al inicio'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
