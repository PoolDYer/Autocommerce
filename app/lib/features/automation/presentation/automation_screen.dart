import 'package:flutter/material.dart';

import '../../../shared/widgets/app_widgets.dart';

class AutomationScreen extends StatefulWidget {
  const AutomationScreen({super.key});

  @override
  State<AutomationScreen> createState() => _AutomationScreenState();
}

class _AutomationScreenState extends State<AutomationScreen> {
  bool _enabled = true;
  bool _onlyDuringBusinessHours = true;
  final bool _handoffOnPaymentEvidence = true;

  @override
  Widget build(BuildContext context) {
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
                  value: _enabled,
                  onChanged: (value) => setState(() => _enabled = value),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Respetar horario comercial'),
                  subtitle: const Text(
                    'Informa horario de atención fuera de turno sin prometer entregas inmediatas.',
                  ),
                  value: _onlyDuringBusinessHours,
                  onChanged: (value) =>
                      setState(() => _onlyDuringBusinessHours = value),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Derivar capturas y reclamos a operador'),
                  subtitle: const Text(
                    'Obligatorio: el asistente nunca confirma pagos a partir de capturas o mensajes.',
                  ),
                  value: _handoffOnPaymentEvidence,
                  onChanged: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Mensaje de bienvenida'),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '¡Hola! Soy el asistente automático de Sabor Huamanga (DEMO). '
                'Puedo informarte precios reales de nuestra carta, horarios o armar un pedido para tu confirmación.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
