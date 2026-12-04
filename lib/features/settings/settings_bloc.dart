import 'dart:async';
import 'dart:core';
import 'dart:developer';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:exolve_voice_sdk/communicator/call_client.dart';
import 'package:exolve_voice_sdk/communicator/configuration_manager.dart';
import 'package:exolve_voice_sdk/communicator/configuration.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_voice_example/core/telecom/telecom_manager_interface.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../constants/ringtone.dart';
import '../../core/models/settings.dart';
import '../../core/share/share_provider.dart';

part 'settings_event.dart';
part 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final ITelecomManager telecomManager;

  final ConfigurationManager configurationManager = ConfigurationManager();

  Timer? _saveDebounce;

  /// Becomes true once the persisted settings are loaded. Persistence
  /// listeners must not save before that to avoid writing initial
  /// defaults over the stored values.
  bool _settingsLoaded = false;

  SettingsBloc({required this.telecomManager})
    : super(const SettingsState.initial()) {
    telecomManager.getSettings().then((settings) {
      log("SettingsBloc: getSettingsUseCase when bloc starts");
      add(SettingsLoadedEvent(settings: settings));
    });

    telecomManager.getVersionInfo().then((versionInfo) {
      log("SettingsBloc: getVersionInfo when bloc starts");
      add(
        VersionInfoLoadedEvent(
          data:
              'SDK ver.${versionInfo.buildVersion} env:${(versionInfo.environment.isNotEmpty) ? versionInfo.environment : "default"}',
        ),
      );
    });

    on<SettingsLoadedEvent>((event, emit) async {
      log("SettingsBloc: SettingsLoadedEvent when bloc starts");
      emit(
        SettingsState.copy(
          copied: state,
          isDetectLocationEnabled: event.settings.isDetectLocationEnabled,
          isRingtoneEnabled: event.settings.isRingtoneEnabled,
          registrationMode: event.settings.registrationMode,
          logLevel: event.settings.logLevel,
          sipTraceEnabled: event.settings.sipTraceEnabled,
          callStyleNotificationsEnabled:
              event.settings.callStyleNotificationsEnabled,
          notifyInForegroundEnabled: event.settings.notifyInForegroundEnabled,
          callContext: event.settings.callContext,
          telecomIntegrationMode: event.settings.telecomIntegrationMode,
        ),
      );
      _settingsLoaded = true;
    });

    on<VersionInfoLoadedEvent>((event, emit) async {
      log("SettingsBloc: VersionInfoLoadedEvent when bloc starts");
      emit(
        SettingsState.copy(copied: state, sdkVersionDescriprion: event.data),
      );
    });

    on<ShareLogsEvent>((event, emit) async {
      _shareLogs(event.context);
    });

    on<ClearLogsEvent>((event, emit) async {
      try {
        final removed = await ShareProvider().removeOldLogs();
        Fluttertoast.showToast(
          msg: removed == 0 ? 'No old logs to clear' : 'Old logs cleared',
        );
      } catch (error) {
        log('SettingsBloc: clear logs failed', error: error);
        Fluttertoast.showToast(msg: 'Could not clear old logs');
      }
    });

    on<SettingsDetectLocationEvent>((event, emit) async {
      configurationManager.setDetectLocationEnabled(event.enabled);
      emit(
        SettingsState.copy(
          copied: state,
          isDetectLocationEnabled: event.enabled,
        ),
      );
    });

    on<SettingsRingtoneEvent>((event, emit) async {
      configurationManager.setAndroidRingtoneEnabled(event.enabled);
      emit(SettingsState.copy(copied: state, isRingtoneEnabled: event.enabled));
    });

    on<SettingsRegistrationModeEvent>((event, emit) async {
      configurationManager.setRegistrationMode(event.mode);
      emit(SettingsState.copy(copied: state, registrationMode: event.mode));
    });

    on<SettingsLogLevelEvent>((event, emit) async {
      emit(SettingsState.copy(copied: state, logLevel: event.logLevel));
    });

    on<SettingsSipTraceEvent>((event, emit) async {
      configurationManager.setSipTraceEnabled(event.enabled);
      emit(SettingsState.copy(copied: state, sipTraceEnabled: event.enabled));
    });

    on<SettingsCallStyleEvent>((event, emit) async {
      emit(
        SettingsState.copy(
          copied: state,
          callStyleNotificationsEnabled: event.enabled,
        ),
      );
    });

    on<SettingsNotifyInForegroundEvent>((event, emit) {
      emit(
        SettingsState.copy(
          copied: state,
          notifyInForegroundEnabled: event.enabled,
        ),
      );
    });

    on<SettingsCallContextEvent>((event, emit) {
      emit(SettingsState.copy(copied: state, callContext: event.callContext));
    });

    on<SettingsTelecomModeEvent>((event, emit) async {
      // Note: the SDK applies the mode asynchronously; the setter completing
      // does not mean getTelecomIntegrationMode() already returns the new value.
      try {
        await configurationManager.setTelecomIntegrationMode(event.mode);
      } catch (error, stackTrace) {
        event.completion.completeError(error, stackTrace);
        return;
      }
      emit(
        SettingsState.copy(copied: state, telecomIntegrationMode: event.mode),
      );
      event.completion.complete();
    });
  } // SettingsBloc constructor

  /// Reacts to settings state changes the same way react-native-voice-example
  /// does with its redux listener (persist.ts): debounced 250 ms persistence
  /// of the app settings and of the full SDK configuration for the next
  /// launch, including startup from a push notification.
  @override
  void onChange(Change<SettingsState> change) {
    super.onChange(change);
    if (!_settingsLoaded) return;
    final prev = change.currentState;
    final next = change.nextState;
    if (prev.callContext != next.callContext) {
      telecomManager.saveSettings(next.toSettings());
    }
    if (prev.isRingtoneEnabled != next.isRingtoneEnabled ||
        prev.isDetectLocationEnabled != next.isDetectLocationEnabled ||
        prev.registrationMode != next.registrationMode ||
        prev.logLevel != next.logLevel ||
        prev.sipTraceEnabled != next.sipTraceEnabled ||
        prev.callStyleNotificationsEnabled !=
            next.callStyleNotificationsEnabled ||
        prev.notifyInForegroundEnabled != next.notifyInForegroundEnabled ||
        prev.telecomIntegrationMode != next.telecomIntegrationMode) {
      _saveDebounce?.cancel();
      _saveDebounce = Timer(
        const Duration(milliseconds: 250),
        _persistSettings,
      );
    }
  }

  @override
  Future<void> close() {
    _saveDebounce?.cancel();
    return super.close();
  }

  /// Persist the current settings both to the app settings storage and to
  /// the SDK startup configuration (Android).
  void _persistSettings() {
    telecomManager.saveSettings(state.toSettings());
    _saveConfiguration();
  }

  /// Android only. Persist the full SDK configuration and registration mode
  /// for the next launch (including startup from a push notification),
  /// same as react-native-voice-example does via persist.ts.
  Future<void> _saveConfiguration() async {
    if (!Platform.isAndroid) return;
    try {
      await CallClient().saveConfiguration(
        configuration: Configuration(
          logConfiguration: LogConfiguration(logLevel: state.logLevel),
          enableSipTrace: state.sipTraceEnabled,
          enableNotifications: true,
          enableSecureConnection: false,
          enableDetectLocation: state.isDetectLocationEnabled,
          androidTelecomIntegrationMode: state.telecomIntegrationMode,
          notifyInForeground: state.notifyInForegroundEnabled,
          callKitConfiguration: CallKitConfiguration(
            includeInRecents: true,
            dtmfEnabled: false,
          ),
          androidNotificationConfiguration: AndroidNotificationConfiguration(
            enableRingtone: state.isRingtoneEnabled,
            ringtoneUri: androidCustomRingtoneUri,
            preferredCallStyleNotifications:
                state.callStyleNotificationsEnabled,
          ),
        ),
        mode: state.registrationMode,
      );
      log("SettingsBloc: SDK startup configuration saved");
    } catch (error) {
      log("SettingsBloc: saveConfiguration failed: $error");
    }
  }

  Future<void> _shareLogs(BuildContext context) async {
    log("SettingsBloc: shareLogs");
    await ShareProvider().share(context).then((message) {
      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.CENTER,
        timeInSecForIosWeb: 3,
        backgroundColor: Colors.grey,
        textColor: Colors.black,
        fontSize: 14.0,
      );
    });
  }
}
