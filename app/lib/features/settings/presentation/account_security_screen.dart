import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_session.dart';

class AccountSecurityScreen extends ConsumerWidget {
  const AccountSecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final currentRole = session?.role ?? UserRole.owner;

    return Scaffold(
      appBar: AppBar(title: const Text('Cuenta y seguridad')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session?.displayName ?? 'Sin sesión',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(session?.email ?? ''),
                  const SizedBox(height: 12),
                  const Text(
                    'Simular rol (solo pruebas de interfaz en Fase 1):',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<UserRole>(
                    segments: const [
                      ButtonSegment(
                        value: UserRole.owner,
                        label: Text('Propietario'),
                      ),
                      ButtonSegment(
                        value: UserRole.operator,
                        label: Text('Operador'),
                      ),
                    ],
                    selected: {currentRole},
                    onSelectionChanged: (selection) {
                      ref
                          .read(authSessionProvider.notifier)
                          .switchRole(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Seguridad y privacidad'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.shield_outlined),
                  title: Text('Aislamiento multiempresa (RLS)'),
                  subtitle: Text(
                    'Políticas estrictas por business_id y rol en PostgreSQL (Fase 2).',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Cerrar sesión'),
                  onTap: () {
                    ref.read(authSessionProvider.notifier).signOut();
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined),
                  title: const Text('Solicitar eliminación de cuenta'),
                  subtitle: const Text(
                    'Requiere confirmación explícita y flujo backend (Google Play / Ley 29733).',
                  ),
                  onTap: () {
                    showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Eliminación de cuenta'),
                        content: const Text(
                          'En Fase 2/9 este flujo enviará una solicitud autenticada al endpoint account-deletion respetando obligaciones legales de conservación.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Entendido'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
