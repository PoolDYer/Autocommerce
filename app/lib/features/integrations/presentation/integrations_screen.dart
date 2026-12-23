import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../../auth/data/fake_auth_repository.dart';

class IntegrationsScreen extends ConsumerWidget {
  const IntegrationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final isOwner = session?.canManageBillingAndSecrets ?? false;

    if (!isOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Integraciones')),
        body: const StateFeedbackView(
          kind: ViewStateKind.sessionExpired,
          title: 'Acceso restringido al Propietario',
          description:
              'Por seguridad, el rol Operador no puede consultar ni modificar integraciones ni credenciales del negocio.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Integraciones')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          StatusBadge(
            label: 'Separación estricta: Mock · Sandbox · Producción',
            icon: Icons.security_outlined,
            tone: BadgeTone.info,
          ),
          SizedBox(height: 16),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.chat_outlined),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'WhatsApp Business Platform (Cloud API)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  StatusBadge(
                    label: 'Fase 1: Simulador local · Fase 5: Número de prueba',
                    icon: Icons.science_outlined,
                    tone: BadgeTone.warning,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Los tokens de Meta jamás se almacenan en la app Android; '
                    'residen exclusivamente en secretos del servidor.',
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.account_balance_wallet_outlined),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Proveedor de pagos del comercio (Culqi Sandbox)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  StatusBadge(
                    label: 'Fase 6: Integración sandbox pendiente',
                    icon: Icons.hourglass_empty_outlined,
                    tone: BadgeTone.neutral,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Cada comercio debe ser titular de su propia cuenta habilitada. '
                    'La plataforma nunca recauda dinero de terceros en una cuenta propia.',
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
