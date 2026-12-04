import 'package:equatable/equatable.dart';
import 'package:exolve_voice_sdk/communicator/configuration.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_mode.dart';

class Settings extends Equatable {
  final bool isRingtoneEnabled;
  final bool isDetectLocationEnabled;
  final bool sipTraceEnabled;
  final bool callStyleNotificationsEnabled;
  final bool notifyInForegroundEnabled;
  final String callContext;
  late final RegistrationMode registrationMode;
  late final LogLevel logLevel;
  final AndroidTelecomIntegrationMode telecomIntegrationMode;
  Settings({
    required this.isRingtoneEnabled,
    required this.isDetectLocationEnabled,
    required this.registrationMode,
    this.logLevel = LogLevel.debug,
    this.sipTraceEnabled = true,
    this.callStyleNotificationsEnabled = false,
    this.notifyInForegroundEnabled = true,
    this.callContext = '',
    this.telecomIntegrationMode =
        AndroidTelecomIntegrationMode.selfManagedService,
  });

  Settings.fromJson(Map<String, dynamic> json)
    : isRingtoneEnabled = json['isRingtoneEnabled'],
      isDetectLocationEnabled = json['isDetectLocationEnabled'],
      sipTraceEnabled = json['sipTraceEnabled'] ?? true,
      callStyleNotificationsEnabled =
          json['callStyleNotificationsEnabled'] ?? false,
      notifyInForegroundEnabled =
          json['notifyInForegroundEnabled'] as bool? ?? true,
      callContext = json['callContext'] as String? ?? '',
      telecomIntegrationMode = AndroidTelecomIntegrationMode.values.firstWhere(
        (e) => e.name == json['telecomIntegrationMode'],
        orElse: () => AndroidTelecomIntegrationMode.selfManagedService,
      ) {
    try {
      registrationMode = RegistrationMode.fromString(json['registrationMode']);
    } catch (e) {
      registrationMode = RegistrationMode.whenActive;
    }
    logLevel = LogLevel.values.firstWhere(
      (e) => e.name == json['logLevel'],
      orElse: () => LogLevel.debug,
    );
  }

  @override
  List<Object> get props => [
    isRingtoneEnabled,
    isDetectLocationEnabled,
    sipTraceEnabled,
    callStyleNotificationsEnabled,
    notifyInForegroundEnabled,
    callContext,
    registrationMode,
    logLevel,
    telecomIntegrationMode,
  ];

  Map<String, dynamic> toJson() => {
    'isRingtoneEnabled': isRingtoneEnabled,
    'isDetectLocationEnabled': isDetectLocationEnabled,
    'sipTraceEnabled': sipTraceEnabled,
    'callStyleNotificationsEnabled': callStyleNotificationsEnabled,
    'notifyInForegroundEnabled': notifyInForegroundEnabled,
    'callContext': callContext,
    'registrationMode': registrationMode.nativeEnumString,
    'logLevel': logLevel.name,
    'telecomIntegrationMode': telecomIntegrationMode.name,
  };
}
