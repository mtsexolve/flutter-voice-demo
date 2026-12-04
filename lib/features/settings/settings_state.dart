part of 'settings_bloc.dart';

@immutable
class SettingsState implements Equatable {
  final bool isRingtoneEnabled;
  final bool isDetectLocationEnabled;
  final RegistrationMode registrationMode;
  final LogLevel logLevel;
  final bool sipTraceEnabled;
  final bool callStyleNotificationsEnabled;
  final bool notifyInForegroundEnabled;
  final String callContext;
  final AndroidTelecomIntegrationMode telecomIntegrationMode;
  final String? sdkVersionDescriprion;

  const SettingsState({
    required this.isRingtoneEnabled,
    required this.isDetectLocationEnabled,
    required this.registrationMode,
    required this.logLevel,
    required this.sipTraceEnabled,
    required this.callStyleNotificationsEnabled,
    this.notifyInForegroundEnabled = true,
    this.callContext = '',
    required this.telecomIntegrationMode,
    this.sdkVersionDescriprion,
  });

  SettingsState.copy({
    required SettingsState copied,
    bool? isRingtoneEnabled,
    bool? isDetectLocationEnabled,
    String? sdkVersionDescriprion,
    RegistrationMode? registrationMode,
    LogLevel? logLevel,
    bool? sipTraceEnabled,
    bool? callStyleNotificationsEnabled,
    bool? notifyInForegroundEnabled,
    String? callContext,
    AndroidTelecomIntegrationMode? telecomIntegrationMode,
  }) : isRingtoneEnabled = isRingtoneEnabled ?? copied.isRingtoneEnabled,
       isDetectLocationEnabled =
           isDetectLocationEnabled ?? copied.isDetectLocationEnabled,
       registrationMode = registrationMode ?? copied.registrationMode,
       logLevel = logLevel ?? copied.logLevel,
       sipTraceEnabled = sipTraceEnabled ?? copied.sipTraceEnabled,
       callStyleNotificationsEnabled =
           callStyleNotificationsEnabled ??
           copied.callStyleNotificationsEnabled,
       notifyInForegroundEnabled =
           notifyInForegroundEnabled ?? copied.notifyInForegroundEnabled,
       callContext = callContext ?? copied.callContext,
       telecomIntegrationMode =
           telecomIntegrationMode ?? copied.telecomIntegrationMode,
       sdkVersionDescriprion =
           sdkVersionDescriprion ?? copied.sdkVersionDescriprion;

  const SettingsState.initial({
    this.sdkVersionDescriprion = "",
    this.isRingtoneEnabled = false,
    this.isDetectLocationEnabled = true,
    this.registrationMode = RegistrationMode.whenActive,
    this.logLevel = LogLevel.debug,
    this.sipTraceEnabled = false,
    this.callStyleNotificationsEnabled = false,
    this.notifyInForegroundEnabled = true,
    this.callContext = '',
    this.telecomIntegrationMode =
        AndroidTelecomIntegrationMode.selfManagedService,
  });

  /// Convert the settings-related part of the state to the persisted model.
  Settings toSettings() => Settings(
    isRingtoneEnabled: isRingtoneEnabled,
    isDetectLocationEnabled: isDetectLocationEnabled,
    sipTraceEnabled: sipTraceEnabled,
    callStyleNotificationsEnabled: callStyleNotificationsEnabled,
    notifyInForegroundEnabled: notifyInForegroundEnabled,
    callContext: callContext,
    registrationMode: registrationMode,
    logLevel: logLevel,
    telecomIntegrationMode: telecomIntegrationMode,
  );

  @override
  List<Object?> get props => [];

  @override
  bool? get stringify => true;
}
