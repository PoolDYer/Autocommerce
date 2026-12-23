import 'package:flutter/material.dart';

import '../../../shared/widgets/app_widgets.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayuda')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          StatusBadge(
            label: 'Integraciones 100% oficiales · Sin bots no autorizados',
            icon: Icons.verified_user_outlined,
            tone: BadgeTone.success,
          ),
          SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.science_outlined),
                  title: Text('¿Qué es el modo DEMO?'),
                  subtitle: Text(
                    'Permite probar el flujo de catálogo, conversaciones, pedidos y planes con datos ficticios antes de conectar cuentas reales.',
                  ),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.chat_outlined),
                  title: Text('¿Cómo se conectará WhatsApp?'),
                  subtitle: Text(
                    'Mediante WhatsApp Business Platform (Cloud API oficial). Nunca usamos WhatsApp Web ni permisos de accesibilidad.',
                  ),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.payments_outlined),
                  title: Text('¿Cómo se confirman los pagos?'),
                  subtitle: Text(
                    'Solo por confirmación autoritativa del proveedor de pagos del comercio o mediante conciliación manual auditada por un operador.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
