part of 'settings_bloc.dart';

@immutable
abstract class SettingsEvent {}

/// Delivers the persisted settings into the bloc state at startup.
/// Only updates the state: the SDK was already initialized with these
/// values in main(), so no SDK setters are invoked.
class SettingsLoadedEvent extends SettingsEvent {
  final Settings settings;
  SettingsLoadedEvent({required this.settings});
}

class VersionInfoLoadedEvent extends SettingsEvent {
  final String data;
  VersionInfoLoadedEvent({required this.data});
}

class ShareLogsEvent extends SettingsEvent {
  final BuildContext context;
  ShareLogsEvent({required this.context});
}

class ClearLogsEvent extends SettingsEvent {}

class SettingsDetectLocationEvent extends SettingsEvent {
  final bool enabled;
  SettingsDetectLocationEvent({required this.enabled});
}

class SettingsRingtoneEvent extends SettingsEvent {
  final bool enabled;
  SettingsRingtoneEvent({required this.enabled});
}

class SettingsRegistrationModeEvent extends SettingsEvent {
  final RegistrationMode mode;
  SettingsRegistrationModeEvent({required this.mode});
}

class SettingsLogLevelEvent extends SettingsEvent {
  final LogLevel logLevel;
  SettingsLogLevelEvent({required this.logLevel});
}

class SettingsSipTraceEvent extends SettingsEvent {
  final bool enabled;
  SettingsSipTraceEvent({required this.enabled});
}

class SettingsCallStyleEvent extends SettingsEvent {
  final bool enabled;
  SettingsCallStyleEvent({required this.enabled});
}

class SettingsCallContextEvent extends SettingsEvent {
  final String callContext;
  SettingsCallContextEvent({required this.callContext});
}

class SettingsNotifyInForegroundEvent extends SettingsEvent {
  final bool enabled;
  SettingsNotifyInForegroundEvent({required this.enabled});
}

class SettingsTelecomModeEvent extends SettingsEvent {
  final AndroidTelecomIntegrationMode mode;
  final completion = Completer<void>();
  SettingsTelecomModeEvent({required this.mode});
}
