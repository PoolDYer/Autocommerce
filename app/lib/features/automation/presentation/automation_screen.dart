import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../application/automation_controller.dart';

class AutomationScreen extends ConsumerWidget {
  const AutomationScreen({super.key});

  Future<void> _editWelcomeMessage(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final controller = TextEditingController(text: current);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Editar mensaje de bienvenida'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Mensaje inicial del asistente',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated == null || !context.mounted) return;

    final res = await ref
        .read(automationConfigProvider.notifier)
        .setWelcomeMessage(updated);
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (_) => 'Mensaje de bienvenida actualizado.',
      onFailure: (e) => e.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(automationConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Automatización')),
      body: MotionList(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionIntro(
            icon: Icons.smart_toy_outlined,
            title: 'Respuestas automáticas',
            description:
                'Elige cuándo responde el asistente y cuándo interviene tu equipo.',
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Activar asistente'),
                  subtitle: const Text(
                    'Usa el catálogo, los horarios y las preguntas frecuentes.',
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
                    'Las capturas y los mensajes nunca confirman un pago.',
                  ),
                  value: config.handoffOnPaymentEvidence,
                  onChanged: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Mensaje de bienvenida',
            action: TextButton(
              onPressed: () =>
                  _editWelcomeMessage(context, ref, config.welcomeMessage),
              child: const Text('Editar'),
            ),
          ),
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
