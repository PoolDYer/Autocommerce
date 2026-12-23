import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

enum BadgeTone { neutral, info, success, warning, danger }

/// Insignia de estado accesible: siempre combina ícono + texto + color.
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
    final scheme = Theme.of(context).colorScheme;

    final (Color bg, Color fg) = switch (tone) {
      BadgeTone.success => (AppColors.successContainer, AppColors.success),
      BadgeTone.warning => (AppColors.warningContainer, AppColors.warning),
      BadgeTone.danger => (AppColors.dangerContainer, AppColors.danger),
      BadgeTone.info => (AppColors.infoContainer, AppColors.info),
      BadgeTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner permanente para identificar claramente el modo DEMO con datos ficticios.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({
    required this.environmentLabel,
    this.onOpenHelp,
    super.key,
  });

  final String environmentLabel;
  final VoidCallback? onOpenHelp;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.warningContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const Icon(
                Icons.science_outlined,
                size: 18,
                color: AppColors.warning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'MODO $environmentLabel · Datos ficticios · Sin envíos ni cobros reales',
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onOpenHelp != null)
                TextButton(
                  onPressed: onOpenHelp,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.warning,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Info'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        ?action,
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
    this.tone = BadgeTone.info,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? subtitle;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (Color iconBg, Color iconFg) = switch (tone) {
      BadgeTone.success => (AppColors.successContainer, AppColors.success),
      BadgeTone.warning => (AppColors.warningContainer, AppColors.warning),
      BadgeTone.danger => (AppColors.dangerContainer, AppColors.danger),
      BadgeTone.info => (AppColors.infoContainer, AppColors.info),
      BadgeTone.neutral => (
        Theme.of(context).colorScheme.surfaceContainerHighest,
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconFg),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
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
    final (IconData icon, Color color) = switch (kind) {
      ViewStateKind.loading => (Icons.sync, AppColors.primary),
      ViewStateKind.empty => (
        Icons.inbox_outlined,
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      ViewStateKind.error => (Icons.error_outline, AppColors.danger),
      ViewStateKind.offline => (Icons.wifi_off_outlined, AppColors.warning),
      ViewStateKind.sessionExpired => (
        Icons.lock_clock_outlined,
        AppColors.warning,
      ),
      ViewStateKind.planLimit => (
        Icons.workspace_premium_outlined,
        AppColors.secondary,
      ),
    };

    return Center(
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
                  if (kind == ViewStateKind.loading)
                    const SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(),
                    )
                  else
                    Icon(icon, size: 40, color: color),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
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
                    const SizedBox(height: 16),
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
    );
  }
}
