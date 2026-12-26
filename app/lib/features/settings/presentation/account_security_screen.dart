import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_session.dart';

class AccountSecurityScreen extends ConsumerWidget {
  const AccountSecurityScreen({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _showDeleteAccountDialog(
    BuildContext context,
    WidgetRef ref,
    bool isDemo,
  ) async {
    if (isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Eliminación de cuenta'),
          content: const Text(
            'Estás en modo DEMO. No se envió ninguna solicitud ni se eliminaron datos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      return;
    }

    final result = await showDialog<({String confirmation, String reason})>(
      context: context,
      builder: (_) => const _ConfirmDeleteAccountDialog(),
    );
    if (result == null || !context.mounted) return;

    final outcome = await ref
        .read(authSessionProvider.notifier)
        .requestAccountDeletion(
          confirmation: result.confirmation,
          reason: result.reason,
        );
    if (!context.mounted) return;
    final msg = outcome.fold(
      onSuccess: (_) => 'Tu cuenta y accesos fueron eliminados correctamente.',
      onFailure: (error) => error.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final config = ref.watch(appConfigProvider);
    final isDemo = config.isDemoMode;
    final currentRole = session?.role ?? UserRole.owner;

    return Scaffold(
      appBar: AppBar(title: const Text('Cuenta y seguridad')),
      body: MotionList(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InitialsAvatar(
                    name: session?.displayName ?? 'Inbly',
                    radius: 25,
                  ),
                  const SizedBox(height: 12),
                  MotionValue(
                    session?.displayName ?? 'Sin sesión',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(session?.email ?? ''),
                  if (isDemo) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Rol de prueba · DEMO',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<UserRole>(
                      showSelectedIcon: false,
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
                  ] else ...[
                    const SizedBox(height: 10),
                    StatusBadge(
                      label: 'Rol asignado: ${currentRole.displayLabel}',
                      icon: Icons.verified_user_outlined,
                      tone: BadgeTone.info,
                    ),
                  ],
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
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text('Acceso por negocio'),
                  subtitle: Text(
                    isDemo
                        ? 'En la demo puedes explorar los permisos de cada rol.'
                        : 'Tus datos están aislados por negocio con Row Level Security.',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Política de privacidad'),
                  subtitle: Text(config.privacyPolicyUrl),
                  onTap: () => _openUrl(config.privacyPolicyUrl),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Términos y condiciones'),
                  subtitle: Text(config.termsOfServiceUrl),
                  onTap: () => _openUrl(config.termsOfServiceUrl),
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
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: const Text('Solicitar eliminación de cuenta'),
                  subtitle: Text(
                    isDemo
                        ? 'La eliminación no está disponible en la demo.'
                        : 'Elimina permanentemente tu usuario, tokens y accesos.',
                  ),
                  onTap: () => _showDeleteAccountDialog(context, ref, isDemo),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmDeleteAccountDialog extends StatefulWidget {
  const _ConfirmDeleteAccountDialog();

  @override
  State<_ConfirmDeleteAccountDialog> createState() =>
      _ConfirmDeleteAccountDialogState();
}

class _ConfirmDeleteAccountDialogState
    extends State<_ConfirmDeleteAccountDialog> {
  final _confirmController = TextEditingController();
  final _reasonController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _confirmController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Eliminar cuenta permanentemente'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Esta acción revoca tus accesos y elimina tu cuenta de Inbly. '
            'Escribe ELIMINAR para confirmar.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmController,
            decoration: InputDecoration(
              labelText: 'Confirmación (ELIMINAR)',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonController,
            decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () {
            if (_confirmController.text.trim().toUpperCase() != 'ELIMINAR') {
              setState(() => _error = 'Debes escribir ELIMINAR exactamente.');
              return;
            }
            Navigator.of(context).pop((
              confirmation: _confirmController.text.trim(),
              reason: _reasonController.text.trim(),
            ));
          },
          child: const Text('Eliminar cuenta'),
        ),
      ],
    );
  }
}
