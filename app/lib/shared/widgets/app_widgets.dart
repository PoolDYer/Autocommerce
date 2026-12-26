import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/app_theme.dart';
import 'app_motion.dart';
import 'inbly_logo.dart';

enum BadgeTone { neutral, info, success, warning, danger }

extension TonePalette on BadgeTone {
  (Color, Color) colors(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return switch (this) {
      BadgeTone.success =>
        dark
            ? (const Color(0xFF123E38), AppColors.mint)
            : (AppColors.successContainer, AppColors.success),
      BadgeTone.warning =>
        dark
            ? (const Color(0xFF49331E), const Color(0xFFFFCF82))
            : (AppColors.warningContainer, AppColors.warning),
      BadgeTone.danger => (scheme.errorContainer, scheme.onErrorContainer),
      BadgeTone.info => (scheme.primaryContainer, scheme.onPrimaryContainer),
      BadgeTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
  }
}

/// Insignia de estado accesible: siempre combina ícono + texto + color + borde sutil.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.icon,
    this.tone = BadgeTone.neutral,
    super.key,
  });

  final String label;
  final IconData icon;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = tone.colors(context);

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : MotionTokens.fast,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.subtitle,
    this.action,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.55,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

/// Tarjeta KPI ejecutiva con tipografía tabular, ícono en contenedor suave y sombra sutil.
class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
    this.tone = BadgeTone.info,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? subtitle;
  final BadgeTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = tone.colors(context);
    return TactileCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: fg),
              ),
              const Spacer(),
              if (onTap != null)
                Icon(
                  LucideIcons.arrowUpRight,
                  size: 17,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: MotionValue(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Avatar circular con iniciales para clientes y miembros del equipo.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    required this.name,
    this.radius = 20,
    this.tone = BadgeTone.info,
    super.key,
  });

  final String name;
  final double radius;
  final BadgeTone tone;

  String get _initials {
    final clean = name.replaceAll('(DEMO)', '').trim();
    final parts = clean
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'IB';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = tone.colors(context);

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      foregroundColor: fg,
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: radius * 0.65,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}

enum ViewStateKind { loading, empty, error, offline, sessionExpired, planLimit }

/// Vista reutilizable para estados de carga, vacío, error, sin internet, sesión expirada y límite.
class StateFeedbackView extends StatelessWidget {
  const StateFeedbackView({
    required this.kind,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final ViewStateKind kind;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (kind) {
      ViewStateKind.loading => (LucideIcons.refreshCw, BadgeTone.info),
      ViewStateKind.empty => (LucideIcons.inbox, BadgeTone.neutral),
      ViewStateKind.error => (LucideIcons.circleAlert, BadgeTone.danger),
      ViewStateKind.offline => (LucideIcons.wifiOff, BadgeTone.warning),
      ViewStateKind.sessionExpired => (
        LucideIcons.lockKeyhole,
        BadgeTone.warning,
      ),
      ViewStateKind.planLimit => (LucideIcons.crown, BadgeTone.warning),
    };
    final (bg, color) = tone.colors(context);

    return Center(
      child: SingleChildScrollView(
        child: MotionEntrance(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: kind == ViewStateKind.loading
                              ? const InblyLogo.symbol(width: 36)
                              : Icon(icon, size: 30, color: color),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (actionLabel != null && onAction != null) ...[
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: onAction,
                          child: Text(actionLabel!),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionIntro extends StatelessWidget {
  const SectionIntro({
    required this.icon,
    required this.title,
    required this.description,
    super.key,
  });
  final IconData icon;
  final String title, description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SectionHeader(title: title, subtitle: description),
          ),
        ],
      ),
    );
  }
}

class FilterRow extends StatelessWidget {
  const FilterRow({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(spacing: 8, children: children),
  );
}
