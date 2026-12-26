import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../application/settings_providers.dart';
import '../domain/business_settings_models.dart';

class BusinessConfigScreen extends ConsumerWidget {
  const BusinessConfigScreen({super.key});

  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    BusinessSettingsSnapshot settings,
  ) async {
    final result =
        await showDialog<
          ({
            String address,
            bool supportsPickup,
            bool supportsDelivery,
            List<BusinessHoursEntry> hours,
          })
        >(
          context: context,
          builder: (_) => _EditBusinessProfileDialog(settings: settings),
        );
    if (result == null || !context.mounted) return;

    final outcome = await ref
        .read(businessSettingsProvider.notifier)
        .saveProfile(
          address: result.address,
          supportsPickup: result.supportsPickup,
          supportsDelivery: result.supportsDelivery,
          hours: result.hours,
        );
    if (!context.mounted) return;
    final msg = outcome.fold(
      onSuccess: (_) => 'Información comercial actualizada.',
      onFailure: (e) => e.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showFaqDialog(
    BuildContext context,
    WidgetRef ref, {
    int? editIndex,
    BusinessFaqEntry? existing,
  }) async {
    final result = await showDialog<({String question, String answer})>(
      context: context,
      builder: (_) => _FaqDialog(
        initialQuestion: existing?.question ?? '',
        initialAnswer: existing?.answer ?? '',
        isEdit: editIndex != null,
      ),
    );
    if (result == null || !context.mounted) return;

    if (editIndex != null) {
      final outcome = await ref
          .read(businessSettingsProvider.notifier)
          .updateFaq(
            index: editIndex,
            question: result.question,
            answer: result.answer,
          );
      if (!context.mounted) return;
      final msg = outcome.fold(
        onSuccess: (_) => 'FAQ actualizado.',
        onFailure: (error) => error.userMessage,
      );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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
      appBar: AppBar(
        title: const Text('Configuración de negocio'),
        actions: [
          IconButton(
            tooltip: 'Editar horarios y ubicación',
            onPressed: () => _showEditProfileDialog(context, ref, settings),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFaqDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Agregar FAQ'),
      ),
      body: MotionList(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          const SectionIntro(
            icon: Icons.storefront_outlined,
            title: 'Información del negocio',
            description:
                'El asistente usa estos datos para responder a tus clientes.',
          ),
          SectionHeader(
            title: 'Horarios · ${settings.timezone}',
            action: TextButton(
              onPressed: () => _showEditProfileDialog(context, ref, settings),
              child: const Text('Editar'),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < settings.hours.length; i++) ...[
                  if (i > 0) const Divider(),
                  ListTile(
                    leading: const Icon(Icons.access_time),
                    title: Text(settings.hours[i].daysLabel),
                    subtitle: Text(settings.hours[i].hoursLabel),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Ubicación y entrega'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Dirección comercial'),
                  subtitle: Text(settings.address),
                  onTap: () => _showEditProfileDialog(context, ref, settings),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delivery_dining_outlined),
                  title: const Text('Modalidades activas'),
                  subtitle: Text(settings.fulfillmentModesLabel),
                  onTap: () => _showEditProfileDialog(context, ref, settings),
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
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar FAQ',
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          onPressed: () => _showFaqDialog(
                            context,
                            ref,
                            editIndex: i,
                            existing: settings.faqs[i],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Eliminar FAQ',
                          icon: const Icon(Icons.delete_outline, size: 19),
                          onPressed: () async {
                            final res = await ref
                                .read(businessSettingsProvider.notifier)
                                .deleteFaq(i);
                            if (!context.mounted) return;
                            res.fold(
                              onSuccess: (_) =>
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('FAQ eliminado.'),
                                    ),
                                  ),
                              onFailure: (e) =>
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.userMessage)),
                                  ),
                            );
                          },
                        ),
                      ],
                    ),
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

class _EditBusinessProfileDialog extends StatefulWidget {
  const _EditBusinessProfileDialog({required this.settings});

  final BusinessSettingsSnapshot settings;

  @override
  State<_EditBusinessProfileDialog> createState() =>
      _EditBusinessProfileDialogState();
}

class _EditBusinessProfileDialogState
    extends State<_EditBusinessProfileDialog> {
  late final TextEditingController _addressController;
  late final TextEditingController _weekdayHoursController;
  late final TextEditingController _weekendHoursController;
  late bool _pickup;
  late bool _delivery;
  String? _error;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(text: widget.settings.address);
    _weekdayHoursController = TextEditingController(
      text: widget.settings.hours.isNotEmpty
          ? widget.settings.hours.first.hoursLabel
          : '09:00 – 21:00',
    );
    _weekendHoursController = TextEditingController(
      text: widget.settings.hours.length > 1
          ? widget.settings.hours[1].hoursLabel
          : '10:00 – 22:00',
    );
    _pickup = widget.settings.supportsPickup;
    _delivery = widget.settings.supportsDelivery;
  }

  @override
  void dispose() {
    _addressController.dispose();
    _weekdayHoursController.dispose();
    _weekendHoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Editar negocio y horarios'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _addressController,
            decoration: InputDecoration(
              labelText: 'Dirección comercial',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weekdayHoursController,
            decoration: const InputDecoration(
              labelText: 'Horario lunes a viernes',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weekendHoursController,
            decoration: const InputDecoration(
              labelText: 'Horario sábado y domingo',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Recojo en tienda'),
            value: _pickup,
            onChanged: (v) => setState(() => _pickup = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Delivery local'),
            value: _delivery,
            onChanged: (v) => setState(() => _delivery = v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final addr = _addressController.text.trim();
            if (addr.isEmpty) {
              setState(() => _error = 'Ingresa una dirección comercial.');
              return;
            }
            Navigator.of(context).pop((
              address: addr,
              supportsPickup: _pickup,
              supportsDelivery: _delivery,
              hours: [
                BusinessHoursEntry(
                  daysLabel: 'Lunes a viernes',
                  hoursLabel: _weekdayHoursController.text.trim(),
                ),
                BusinessHoursEntry(
                  daysLabel: 'Sábado y domingo',
                  hoursLabel: _weekendHoursController.text.trim(),
                ),
              ],
            ));
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _FaqDialog extends StatefulWidget {
  const _FaqDialog({
    required this.initialQuestion,
    required this.initialAnswer,
    required this.isEdit,
  });

  final String initialQuestion;
  final String initialAnswer;
  final bool isEdit;

  @override
  State<_FaqDialog> createState() => _FaqDialogState();
}

class _FaqDialogState extends State<_FaqDialog> {
  late final TextEditingController _questionController;
  late final TextEditingController _answerController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController(text: widget.initialQuestion);
    _answerController = TextEditingController(text: widget.initialAnswer);
  }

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
      scrollable: true,
      title: Text(
        widget.isEdit
            ? 'Editar pregunta frecuente'
            : 'Nueva pregunta frecuente',
      ),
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
