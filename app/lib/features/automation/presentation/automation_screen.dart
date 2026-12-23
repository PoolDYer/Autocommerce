import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../application/automation_controller.dart';

class AutomationScreen extends ConsumerWidget {
  const AutomationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(automationConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Automatización')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const StatusBadge(
            label: 'Motor determinista + herramientas validadas (Fase 4)',
            icon: Icons.rule_outlined,
            tone: BadgeTone.info,
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Asistente automático activo'),
                  subtitle: const Text(
                    'Responde consultas usando exclusivamente catálogo, horarios y FAQ del negocio.',
                  ),
                  value: config.enabled,
                  onChanged: (value) => ref
                      .read(automationConfigProvider.notifier)
                      .setEnabled(value),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Respetar horario comercial'),
                  subtitle: const Text(
                    'Informa horario de atención fuera de turno sin prometer entregas inmediatas.',
                  ),
                  value: config.onlyDuringBusinessHours,
                  onChanged: (value) => ref
                      .read(automationConfigProvider.notifier)
                      .setOnlyDuringBusinessHours(value),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Derivar capturas y reclamos a operador'),
                  subtitle: const Text(
                    'Obligatorio: el asistente nunca confirma pagos a partir de capturas o mensajes.',
                  ),
                  value: config.handoffOnPaymentEvidence,
                  onChanged: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Mensaje de bienvenida'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(config.welcomeMessage),
            ),
          ),
        ],
      ),
    );
  }
}
