import 'package:flutter/material.dart';

import '../../../shared/widgets/app_widgets.dart';

class BusinessConfigScreen extends StatelessWidget {
  const BusinessConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración de negocio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          StatusBadge(
            label: 'Fuente verificada para respuestas automáticas (DEMO)',
            icon: Icons.verified_outlined,
            tone: BadgeTone.info,
          ),
          SizedBox(height: 16),
          SectionHeader(title: 'Horarios de atención (America/Lima)'),
          SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.access_time),
                  title: Text('Lunes a viernes'),
                  trailing: Text('12:00 – 22:00'),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.access_time),
                  title: Text('Sábado y domingo'),
                  trailing: Text('12:00 – 23:00'),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          SectionHeader(title: 'Ubicación y modalidades de entrega'),
          SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.location_on_outlined),
                  title: Text('Dirección comercial'),
                  subtitle: Text('Jr. 28 de Julio 240, Ayacucho, Perú'),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.delivery_dining_outlined),
                  title: Text('Modalidades activas'),
                  subtitle: Text(
                    'Recojo en tienda · Delivery zona urbana Ayacucho',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          SectionHeader(title: 'Preguntas frecuentes (FAQ)'),
          SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text('¿Aceptan Yape o Plin?'),
                  subtitle: Text(
                    'Sí, mediante enlace de pago verificado o conciliación manual confirmada por el local.',
                  ),
                ),
                Divider(),
                ListTile(
                  title: Text('¿Cuánto demora el recojo?'),
                  subtitle: Text(
                    'Aproximadamente 15 a 20 minutos tras confirmar el pedido.',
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
