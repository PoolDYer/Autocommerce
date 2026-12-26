import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/inbly_logo.dart';

class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ayuda')),
      body: MotionList(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: InblyLogo(width: 112)),
          const SectionIntro(
            icon: Icons.help_outline,
            title: 'Preguntas frecuentes',
            description:
                'Conoce cómo funcionan los mensajes, los cobros y el soporte legal.',
          ),
          Card(
            child: Column(
              children: [
                if (config.isDemoMode) ...[
                  const ExpansionTile(
                    leading: Icon(Icons.science_outlined),
                    title: Text('¿Qué es el modo DEMO?'),
                    childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 18),
                    children: [
                      Text(
                        'Permite probar el flujo de catálogo, conversaciones, pedidos y planes con datos ficticios antes de conectar cuentas reales.',
                      ),
                    ],
                  ),
                  const Divider(),
                ],
                const ExpansionTile(
                  leading: Icon(Icons.chat_outlined),
                  title: Text('¿Cómo se conecta WhatsApp?'),
                  childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 18),
                  children: [
                    Text(
                      'Mediante WhatsApp Business Platform (Cloud API oficial). Nunca usamos WhatsApp Web ni permisos de accesibilidad.',
                    ),
                  ],
                ),
                const Divider(),
                const ExpansionTile(
                  leading: Icon(Icons.payments_outlined),
                  title: Text('¿Cómo se confirman los pagos?'),
                  childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 18),
                  children: [
                    Text(
                      'El proveedor debe confirmar el pago en servidor. También se admite una conciliación manual auditada por un operador.',
                    ),
                  ],
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.mail_outline),
                  title: const Text('Soporte comercial'),
                  subtitle: Text(config.supportEmail),
                  onTap: () => _openUrl('mailto:${config.supportEmail}'),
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
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Portal web de eliminación de cuenta'),
                  subtitle: Text(config.accountDeletionUrl),
                  onTap: () => _openUrl(config.accountDeletionUrl),
                ),
                if (config.isDemoMode) ...[
                  const Divider(),
                  const ExpansionTile(
                    leading: Icon(Icons.photo_outlined),
                    title: Text('Créditos de fotografías'),
                    childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 18),
                    children: [
                      SelectableText(
                        'Hamburguesas · Unsplash\nhttps://images.unsplash.com/photo-1568901346375-23c9450c58cd\nhttps://images.unsplash.com/photo-1550547660-d9450f859349\nhttps://unsplash.com/license\n\n'
                        'Lomo saltado · Huancavelica03\nhttps://commons.wikimedia.org/wiki/File:LOMO_SALTADO.jpg\nCC BY 4.0 · https://creativecommons.org/licenses/by/4.0/\n\n'
                        'Puca picante con chicharrón de chancho · John PC\nhttps://commons.wikimedia.org/wiki/File:Puca_picante_con_chicharrón_de_chancho.jpg\nCC BY-SA 4.0 · https://creativecommons.org/licenses/by-sa/4.0/\n\n'
                        'Chicha morada · August Dominus\nhttps://commons.wikimedia.org/wiki/File:Chicha_morada.jpg\nCC0 · https://creativecommons.org/publicdomain/zero/1.0/\n\n'
                        'Miniaturas de ejemplo con recorte visual cuadrado. Cada fotografía conserva su licencia.',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
