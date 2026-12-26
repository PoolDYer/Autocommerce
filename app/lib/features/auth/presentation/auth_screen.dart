import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/inbly_logo.dart';
import '../application/auth_controller.dart';
import '../domain/auth_session.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  final _nameController = TextEditingController();
  bool _isRegisterMode = false;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final isDemo = ref.read(appConfigProvider).isDemoMode;
    _emailController = TextEditingController(
      text: isDemo ? 'propietario@saborhuamanga.demo' : '',
    );
    _passwordController = TextEditingController(text: isDemo ? '••••••••' : '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _enterDemo(UserRole role) {
    HapticFeedback.mediumImpact();
    ref.read(authSessionProvider.notifier).signInDemo(role: role);
    context.go(AppRoutes.dashboard);
  }

  Future<void> _submitRemoteAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _errorText = 'Ingresa un correo electrónico válido.');
      return;
    }
    if (password.length < 6) {
      setState(
        () => _errorText = 'La contraseña debe tener al menos 6 caracteres.',
      );
      return;
    }
    if (_isRegisterMode && name.isEmpty) {
      setState(() => _errorText = 'Ingresa tu nombre completo.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final auth = ref.read(authSessionProvider.notifier);
    final result = _isRegisterMode
        ? await auth.signUpWithPassword(
            email: email,
            password: password,
            displayName: name,
          )
        : await auth.signInWithPassword(email: email, password: password);

    if (!mounted) return;
    setState(() => _submitting = false);

    result.fold(
      onSuccess: (session) {
        HapticFeedback.mediumImpact();
        context.go(
          session.onboardingCompleted
              ? AppRoutes.dashboard
              : AppRoutes.onboarding,
        );
      },
      onFailure: (error) {
        setState(() => _errorText = error.userMessage);
      },
    );
  }

  Future<void> _handleForgotPassword() async {
    final config = ref.read(appConfigProvider);
    if (config.isDemoMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La demo usa cuentas de prueba y no requiere una contraseña real.',
          ),
        ),
      );
      return;
    }

    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(
        () => _errorText =
            'Escribe primero tu correo para enviarte el enlace de recuperación.',
      );
      return;
    }
    final res = await ref
        .read(authSessionProvider.notifier)
        .sendPasswordResetEmail(email);
    if (!mounted) return;
    final msg = res.fold(
      onSuccess: (_) =>
          'Enviamos instrucciones de recuperación a tu correo electrónico.',
      onFailure: (e) => e.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final config = ref.watch(appConfigProvider);
    final isDemo = config.isDemoMode;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            MotionEntrance(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: dark
                      ? AppColors.darkHeroGradient
                      : AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: AppColors.mint.withValues(alpha: 0.22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDeep.withValues(alpha: 0.24),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const InblyLogo(width: 146, reversed: true),
                    const SizedBox(height: 20),
                    Text(
                      'Bienvenido a Inbly',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.onHero,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Organiza los pedidos de tu tienda y atiende a tus clientes desde un solo lugar.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.heroMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.mint.withValues(alpha: 0.26),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.shieldCheck,
                            size: 14,
                            color: AppColors.mint,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              isDemo
                                  ? 'DEMO · Usa datos ficticios'
                                  : 'Conexión cifrada · ${config.environment.displayLabel}',
                              style: const TextStyle(
                                color: AppColors.onHero,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            MotionEntrance(
              index: 1,
              child: TactileCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Iniciar sesión'),
                        ),
                        ButtonSegment(value: true, label: Text('Crear cuenta')),
                      ],
                      selected: {_isRegisterMode},
                      onSelectionChanged: (selection) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _isRegisterMode = selection.first;
                          _errorText = null;
                        });
                      },
                    ),
                    const SizedBox(height: 18),
                    if (_isRegisterMode && !isDemo) ...[
                      TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Tu nombre completo',
                          prefixIcon: Icon(LucideIcons.user, size: 18),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(LucideIcons.mail, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: Icon(LucideIcons.lock, size: 18),
                      ),
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorText!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (isDemo) ...[
                      FilledButton.icon(
                        onPressed: () => _enterDemo(UserRole.owner),
                        icon: const Icon(LucideIcons.store, size: 18),
                        label: MotionValue(
                          _isRegisterMode
                              ? 'Crear negocio de prueba'
                              : 'Entrar como propietario',
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => _enterDemo(UserRole.operator),
                        icon: const Icon(LucideIcons.headset, size: 18),
                        label: const Text('Explorar como operador'),
                      ),
                    ] else ...[
                      FilledButton.icon(
                        onPressed: _submitting ? null : _submitRemoteAuth,
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(LucideIcons.logIn, size: 18),
                        label: Text(
                          _isRegisterMode ? 'Crear cuenta' : 'Iniciar sesión',
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _submitting ? null : _handleForgotPassword,
                      child: const Text('¿Olvidaste tu contraseña?'),
                    ),
                    if (!isDemo) ...[
                      const Divider(),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () =>
                                _openExternalUrl(config.privacyPolicyUrl),
                            child: const Text('Política de privacidad'),
                          ),
                          TextButton(
                            onPressed: () =>
                                _openExternalUrl(config.termsOfServiceUrl),
                            child: const Text('Términos'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
