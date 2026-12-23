import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../domain/automation_models.dart';

class AutomationController extends Notifier<AutomationConfig> {
  @override
  AutomationConfig build() {
    return ref.read(automationRepositoryProvider).loadConfig();
  }

  void setEnabled(bool enabled) {
    state = state.copyWith(enabled: enabled);
  }

  void setOnlyDuringBusinessHours(bool value) {
    state = state.copyWith(onlyDuringBusinessHours: value);
  }
}

final automationConfigProvider =
    NotifierProvider<AutomationController, AutomationConfig>(
      AutomationController.new,
    );
