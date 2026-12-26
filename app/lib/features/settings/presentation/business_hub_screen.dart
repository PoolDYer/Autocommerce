import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/inbly_logo.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';

class BusinessHubScreen extends ConsumerWidget {
  const BusinessHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final isOwner = session?.canManageBillingAndSecrets ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Negocio',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          MotionEntrance(
            index: 0,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: isDark
                    ? AppColors.darkHeroGradient
                    : AppColors.heroGradient,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  const InblyLogo.symbol(reversed: true, width: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session?.businessName ?? 'Sin negocio activo',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${session?.displayName ?? 'Invitado'} · ${session?.email ?? ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.heroMuted,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        StatusBadge(
                          label: session?.role.displayLabel ?? 'Sin rol',
                          icon: isOwner
                              ? LucideIcons.shieldCheck
                              : LucideIcons.headset,
                          tone: isOwner ? BadgeTone.info : BadgeTone.warning,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const MotionEntrance(
            index: 1,
            child: SectionHeader(title: 'Gestión'),
          ),
          const SizedBox(height: 10),
          MotionEntrance(
            index: 2,
            child: Card(
              child: Column(
                children: [
                  _HubTile(
                    icon: LucideIcons.clock,
                    tone: BadgeTone.info,
                    title: 'Configuración de negocio',
                    subtitle: 'Horarios, FAQ, ubicación comercial y entrega',
                    onTap: () => context.push(AppRoutes.businessConfig),
                  ),
                  const Divider(indent: 70, endIndent: 16),
                  _HubTile(
                    icon: LucideIcons.bot,
                    tone: BadgeTone.success,
                    title: 'Automatización',
                    subtitle:
                        'Asistente, horarios de respuesta y derivación humana',
                    onTap: () => context.push(AppRoutes.automation),
                  ),
                  const Divider(indent: 70, endIndent: 16),
                  _HubTile(
                    icon: LucideIcons.plug,
                    tone: BadgeTone.warning,
                    title: 'Integraciones oficiales',
                    subtitle: isOwner
                        ? 'WhatsApp Cloud API y pasarela sandbox'
                        : 'Solo visible y gestionable por el Propietario',
                    onTap: () => context.push(AppRoutes.integrations),
                  ),
                  const Divider(indent: 70, endIndent: 16),
                  _HubTile(
                    icon: LucideIcons.chartColumn,
                    tone: BadgeTone.info,
                    title: 'Reportes',
                    subtitle: 'Ventas confirmadas y pagos pendientes',
                    onTap: () => context.push(AppRoutes.reports),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const MotionEntrance(
            index: 3,
            child: SectionHeader(title: 'Cuenta y soporte'),
          ),
          const SizedBox(height: 10),
          MotionEntrance(
            index: 4,
            child: Card(
              child: Column(
                children: [
                  _HubTile(
                    icon: LucideIcons.crown,
                    tone: BadgeTone.warning,
                    title: 'Planes y consumo',
                    subtitle: isOwner
                        ? 'Revisar límites y comparar planes'
                        : 'Solo el Propietario administra suscripciones',
                    onTap: () => context.push(AppRoutes.billing),
                  ),
                  const Divider(indent: 70, endIndent: 16),
                  _HubTile(
                    icon: LucideIcons.shield,
                    tone: BadgeTone.info,
                    title: 'Cuenta y seguridad',
                    subtitle:
                        'Perfil, roles, cierre de sesión y eliminación de cuenta',
                    onTap: () => context.push(AppRoutes.accountSecurity),
                  ),
                  const Divider(indent: 70, endIndent: 16),
                  _HubTile(
                    icon: LucideIcons.slidersHorizontal,
                    tone: BadgeTone.neutral,
                    title: 'Configuración inicial',
                    subtitle: 'Nombre, rubro y opciones de entrega',
                    onTap: () => context.push(AppRoutes.onboarding),
                  ),
                  const Divider(indent: 70, endIndent: 16),
                  _HubTile(
                    icon: LucideIcons.circleHelp,
                    tone: BadgeTone.success,
                    title: 'Centro de ayuda',
                    subtitle: 'Preguntas frecuentes',
                    onTap: () => context.push(AppRoutes.help),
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

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final BadgeTone tone;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = tone.colors(context);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 19, color: fg),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: Icon(
        LucideIcons.chevronRight,
        size: 18,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
