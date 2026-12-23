import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../application/settings_providers.dart';

class BusinessConfigScreen extends ConsumerWidget {
  const BusinessConfigScreen({super.key});

  Future<void> _showAddFaqDialog(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({String question, String answer})>(
      context: context,
      builder: (_) => const _AddFaqDialog(),
    );
    if (result == null || !context.mounted) {
      return;
    }

    final outcome = ref
        .read(businessSettingsProvider.notifier)
        .addFaq(question: result.question, answer: result.answer);
    final message = outcome.fold(
      onSuccess: (_) => 'FAQ agregado al motor de respuestas automáticas.',
      onFailure: (error) => error.userMessage,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(businessSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración de negocio')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddFaqDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Agregar FAQ'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          const StatusBadge(
            label: 'Fuente verificada para respuestas automáticas (DEMO)',
            icon: Icons.verified_outlined,
            tone: BadgeTone.info,
          ),
          const SizedBox(height: 16),
          SectionHeader(title: 'Horarios de atención (${settings.timezone})'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < settings.hours.length; i++) ...[
                  if (i > 0) const Divider(),
                  ListTile(
                    leading: const Icon(Icons.access_time),
                    title: Text(settings.hours[i].daysLabel),
                    trailing: Text(settings.hours[i].hoursLabel),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Ubicación y modalidades de entrega'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Dirección comercial'),
                  subtitle: Text(settings.address),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delivery_dining_outlined),
                  title: const Text('Modalidades activas'),
                  subtitle: Text(settings.fulfillmentModesLabel),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Preguntas frecuentes (FAQ)'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < settings.faqs.length; i++) ...[
                  if (i > 0) const Divider(),
                  ListTile(
                    title: Text(settings.faqs[i].question),
                    subtitle: Text(settings.faqs[i].answer),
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

class _AddFaqDialog extends StatefulWidget {
  const _AddFaqDialog();

  @override
  State<_AddFaqDialog> createState() => _AddFaqDialogState();
}

class _AddFaqDialogState extends State<_AddFaqDialog> {
  final _questionController = TextEditingController();
  final _answerController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  void _submit() {
    final q = _questionController.text.trim();
    final a = _answerController.text.trim();
    if (q.isEmpty || a.isEmpty) {
      setState(() => _errorText = 'Completa la pregunta y su respuesta.');
      return;
    }
    Navigator.of(context).pop((question: q, answer: a));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva pregunta frecuente'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _questionController,
            decoration: const InputDecoration(
              labelText: 'Pregunta (ej. ¿Hacen delivery?)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _answerController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Respuesta verificada',
              errorText: _errorText,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}
