import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/business_settings_models.dart';

final class SupabaseBusinessSettingsRepository
    implements BusinessSettingsRepository {
  const SupabaseBusinessSettingsRepository();

  SupabaseClient get _client => Supabase.instance.client;

  @override
  BusinessSettingsSnapshot loadSettings() => const BusinessSettingsSnapshot(
    address: '',
    fulfillmentModesLabel: 'Recojo en tienda · Delivery local',
    timezone: 'America/Lima',
    hours: [],
    faqs: [],
  );

  @override
  Future<Result<BusinessSettingsSnapshot>> fetchSettings(
    String businessId,
  ) async {
    if (businessId.isEmpty) return Success(loadSettings());
    try {
      final biz = await _client
          .from('businesses')
          .select('timezone, settings')
          .eq('id', businessId)
          .single();

      final faqRows = await _client
          .from('business_faqs')
          .select('id, question, answer')
          .eq('business_id', businessId)
          .eq('active', true)
          .order('created_at', ascending: false);

      final settings = (biz['settings'] as Map<String, dynamic>?) ?? {};
      final supportsPickup = (settings['supports_pickup'] as bool?) ?? true;
      final supportsDelivery = (settings['supports_delivery'] as bool?) ?? true;
      final modes = [
        if (supportsPickup) 'Recojo en tienda',
        if (supportsDelivery) 'Delivery local',
      ].join(' · ');

      final customHours = (settings['hours_summary'] as List<dynamic>?);
      final hours = customHours != null && customHours.isNotEmpty
          ? [
              for (final h in customHours.cast<Map<String, dynamic>>())
                BusinessHoursEntry(
                  daysLabel: (h['days'] as String?) ?? '',
                  hoursLabel: (h['hours'] as String?) ?? '',
                ),
            ]
          : const [
              BusinessHoursEntry(
                daysLabel: 'Lunes a domingo',
                hoursLabel: '09:00 – 21:00',
              ),
            ];

      return Success(
        BusinessSettingsSnapshot(
          address:
              (settings['address'] as String?) ?? 'Sin dirección registrada',
          fulfillmentModesLabel: modes.isEmpty ? 'Sin modalidad activa' : modes,
          timezone: (biz['timezone'] as String?) ?? 'America/Lima',
          supportsPickup: supportsPickup,
          supportsDelivery: supportsDelivery,
          hours: hours,
          faqs: [
            for (final f in faqRows)
              BusinessFaqEntry(
                id: f['id'] as String,
                question: f['question'] as String,
                answer: f['answer'] as String,
              ),
          ],
        ),
      );
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo cargar la configuración del negocio.'),
      );
    }
  }

  @override
  Future<Result<BusinessSettingsSnapshot>> saveBusinessProfile({
    required String businessId,
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
    required List<BusinessHoursEntry> hours,
  }) async {
    try {
      final biz = await _client
          .from('businesses')
          .select('settings')
          .eq('id', businessId)
          .single();
      final current = Map<String, dynamic>.from(
        (biz['settings'] as Map<String, dynamic>?) ?? {},
      );
      current['address'] = address.trim();
      current['supports_pickup'] = supportsPickup;
      current['supports_delivery'] = supportsDelivery;
      current['hours_summary'] = [
        for (final h in hours) {'days': h.daysLabel, 'hours': h.hoursLabel},
      ];
      await _client
          .from('businesses')
          .update({'settings': current})
          .eq('id', businessId);
      return await fetchSettings(businessId);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo guardar la información del negocio.'),
      );
    }
  }

  @override
  Future<Result<BusinessFaqEntry>> upsertFaq({
    required String businessId,
    String? faqId,
    required String question,
    required String answer,
  }) async {
    try {
      if (faqId != null && faqId.isNotEmpty) {
        final row = await _client
            .from('business_faqs')
            .update({'question': question.trim(), 'answer': answer.trim()})
            .eq('id', faqId)
            .eq('business_id', businessId)
            .select('id, question, answer')
            .single();
        return Success(
          BusinessFaqEntry(
            id: row['id'] as String,
            question: row['question'] as String,
            answer: row['answer'] as String,
          ),
        );
      }

      final row = await _client
          .from('business_faqs')
          .insert({
            'business_id': businessId,
            'question': question.trim(),
            'answer': answer.trim(),
            'active': true,
          })
          .select('id, question, answer')
          .single();
      return Success(
        BusinessFaqEntry(
          id: row['id'] as String,
          question: row['question'] as String,
          answer: row['answer'] as String,
        ),
      );
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(NetworkAppError('No se pudo guardar el FAQ.'));
    }
  }

  @override
  Future<Result<void>> deleteFaq({
    required String businessId,
    required String faqId,
  }) async {
    try {
      await _client
          .from('business_faqs')
          .update({'active': false})
          .eq('id', faqId)
          .eq('business_id', businessId);
      return const Success(null);
    } on Exception {
      return const Failure(NetworkAppError('No se pudo eliminar el FAQ.'));
    }
  }

  @override
  Future<Result<List<SalesSeriesPoint>>> fetchSalesSeries({
    required String businessId,
    required bool monthly,
  }) async {
    if (businessId.isEmpty) return const Success([]);
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'get_sales_series',
        params: {
          'p_business_id': businessId,
          'p_granularity': monthly ? 'weekly' : 'daily',
        },
      );
      return Success([
        for (final row in rows.cast<Map<String, dynamic>>())
          SalesSeriesPoint(
            label: (row['bucket_label'] as String?) ?? '',
            amountMinor: (row['amount_minor'] as num?)?.toInt() ?? 0,
          ),
      ]);
    } on Exception {
      return const Success([]);
    }
  }
}
