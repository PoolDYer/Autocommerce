import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/fake_auth_repository.dart';
import '../domain/auth_session.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailController = TextEditingController(
    text: 'propietario@saborhuamanga.demo',
  );
  final _passwordController = TextEditingController(text: '••••••••');
  bool _isRegisterMode = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _enterDemo(UserRole role) {
    ref.read(authSessionProvider.notifier).signInDemo(role: role);
    context.go(AppRoutes.dashboard);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Bienvenido a AutoCommerce')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const StatusBadge(
              label: 'Fase 1 · Entorno DEMO local sin credenciales reales',
              icon: Icons.verified_user_outlined,
              tone: BadgeTone.info,
            ),
            const SizedBox(height: 16),
            Text(
              'Automatiza atención, pedidos y cobros sin cambiar tu canal de ventas.',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Mercado inicial: Ayacucho, Perú · Moneda PEN · Horario America/Lima. '
              'La autenticación real con Supabase Auth se integra en Fase 2.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Iniciar sesión'),
                        ),
                        ButtonSegment(value: true, label: Text('Crear cuenta')),
                      ],
                      selected: {_isRegisterMode},
                      onSelectionChanged: (selection) {
                        setState(() => _isRegisterMode = selection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _enterDemo(UserRole.owner),
                      icon: const Icon(Icons.storefront_outlined),
                      label: Text(
                        _isRegisterMode
                            ? 'Continuar registro DEMO (Propietario)'
                            : 'Ingresar como Propietario (DEMO)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _enterDemo(UserRole.operator),
                      icon: const Icon(Icons.support_agent_outlined),
                      label: const Text('Explorar como Operador (DEMO)'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Recuperación de contraseña se conectará con Supabase Auth en Fase 2.',
                            ),
                          ),
                        );
                      },
                      child: const Text('¿Olvidaste tu contraseña?'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
