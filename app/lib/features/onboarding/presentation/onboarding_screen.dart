import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/inbly_logo.dart';
import '../../auth/application/auth_controller.dart';
import '../../settings/application/settings_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  String _selectedSegment = 'Restaurante';
  bool _supportsPickup = true;
  bool _supportsDelivery = true;
  bool _saving = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final isDemo = ref.read(appConfigProvider).isDemoMode;
    final session = ref.read(authSessionProvider);
    final settings = ref.read(businessSettingsProvider);
    _nameController = TextEditingController(
      text: isDemo
          ? (session?.businessName ?? 'Sabor Huamanga (DEMO)')
          : (session?.onboardingCompleted == true
                ? (session?.businessName ?? '')
                : ''),
    );
    _addressController = TextEditingController(
      text: isDemo
          ? 'Jr. 28 de Julio 240, Ayacucho'
          : (settings.address == 'Sin dirección registrada'
                ? ''
                : settings.address),
    );
    _supportsPickup = settings.supportsPickup;
    _supportsDelivery = settings.supportsDelivery;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() => _nameError = 'Ingresa el nombre de tu negocio.');
      return;
    }

    setState(() => _saving = true);
    final outcome = await ref
        .read(authSessionProvider.notifier)
        .completeOnboarding(
          businessName: trimmedName,
          businessType: _selectedSegment,
          address: _addressController.text.trim(),
          supportsPickup: _supportsPickup,
          supportsDelivery: _supportsDelivery,
        );

    if (outcome.isSuccess && _addressController.text.trim().isNotEmpty) {
      final currentHours = ref.read(businessSettingsProvider).hours;
      await ref
          .read(businessSettingsProvider.notifier)
          .saveProfile(
            address: _addressController.text.trim(),
            supportsPickup: _supportsPickup,
            supportsDelivery: _supportsDelivery,
            hours: currentHours,
          );
    }

    if (!mounted) return;
    setState(() => _saving = false);

    outcome.fold(
      onSuccess: (_) {
        final isDemo = ref.read(appConfigProvider).isDemoMode;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isDemo
                  ? 'Nombre del negocio actualizado en la demo.'
                  : 'Negocio configurado correctamente.',
            ),
          ),
        );
        context.go(AppRoutes.dashboard);
      },
      onFailure: (error) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.userMessage)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(appConfigProvider).isDemoMode;

    return Scaffold(
      appBar: AppBar(title: const Text('Configurar negocio')),
      body: MotionList(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: InblyLogo(width: 112)),
          SectionIntro(
            icon: Icons.storefront_outlined,
            title: 'Tu tienda en Inbly',
            description: isDemo
                ? 'Personaliza la demo. Puedes explorarla sin conectar WhatsApp ni pagos.'
                : 'Completa los datos básicos de tu comercio para activar tu catálogo y pedidos.',
          ),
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
                    isExpanded: true,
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
                      labelText: 'Dirección comercial',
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
                    onPressed: _saving ? null : _submit,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('Guardar y continuar'),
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
