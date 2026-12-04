import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_voice_example/features/settings/settings_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_mode.dart';
import 'package:exolve_voice_sdk/communicator/configuration.dart';
import '../../constants/colors_mts.dart';
import '../../constants/strings_mts.dart';
import '../../core/common_ui/switch_styled.dart';
import '../../core/common_ui/dropdown_menu_styled.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  static final _dialogSecondaryActionStyle = TextButton.styleFrom(
    backgroundColor: ColorsMts.mtsBgGrey,
    foregroundColor: ColorsMts.callCardNumberLabel,
    side: BorderSide.none,
  );
  static final _dialogPrimaryActionStyle = TextButton.styleFrom(
    backgroundColor: ColorsMts.mtsButton,
    foregroundColor: ColorsMts.white,
    side: BorderSide.none,
  );

  final _scrollController = ScrollController();
  final _telecomModeController = TextEditingController();
  bool _telecomModePending = false;

  @override
  void dispose() {
    _scrollController.dispose();
    _telecomModeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          log('settings: _accountController: state: $state');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  thickness: 3,
                  radius: const Radius.circular(3),
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.only(
                      right: 12,
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: _optionsSwitchBlock(context: context),
                  ),
                ),
              ),
              _versionInfoLabel(
                context: context,
                sdkVersionDescriprion: state.sdkVersionDescriprion,
              ),
              _sendLogsButton(context: context),
            ],
          );
        },
      ),
    );
  }

  Widget _optionsSwitchBlock({required BuildContext context}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownMenuStyled(
          labelText: StringsMts.registrationModeLabel,
          onChanged: (String value) {
            try {
              context.read<SettingsBloc>().add(
                SettingsRegistrationModeEvent(
                  mode: RegistrationMode.fromString(value),
                ),
              );
            } catch (e) {
              log("settings: wrong conversion from string to RegistrationMode");
            }
          },
          value: context
              .read<SettingsBloc>()
              .state
              .registrationMode
              .nativeEnumString,
          items: RegistrationMode.values
              .map((e) => e.nativeEnumString)
              .toList(),
        ),
        Visibility(
          visible: Platform.isAndroid,
          child: DropdownMenuStyled(
            labelText: StringsMts.telecomIntegrationModeLabel,
            controller: _telecomModeController,
            enabled: !_telecomModePending,
            onChanged: (String value) {
              try {
                final mode = AndroidTelecomIntegrationMode.values.firstWhere(
                  (e) => e.name == value,
                );
                _changeTelecomMode(context, mode);
              } catch (e) {
                log(
                  "settings: wrong conversion from string to AndroidTelecomIntegrationMode",
                );
              }
            },
            value: context
                .read<SettingsBloc>()
                .state
                .telecomIntegrationMode
                .name,
            items: AndroidTelecomIntegrationMode.values
                .map((e) => e.name)
                .toList(),
          ),
        ),
        SwitchStyled(
          labelText: StringsMts.locationSwitchLabel,
          onChanged: (bool enabled) {
            context.read<SettingsBloc>().add(
              SettingsDetectLocationEvent(enabled: enabled),
            );
          },
          value: context.read<SettingsBloc>().state.isDetectLocationEnabled,
        ),
        Visibility(
          visible: Platform.isAndroid,
          child: SwitchStyled(
            labelText: StringsMts.ringtoneSwitchLabel,
            onChanged: (bool enabled) {
              context.read<SettingsBloc>().add(
                SettingsRingtoneEvent(enabled: enabled),
              );
            },
            value: context.read<SettingsBloc>().state.isRingtoneEnabled,
          ),
        ),
        SwitchStyled(
          labelText: StringsMts.sipTraceSwitchLabel,
          onChanged: (bool enabled) {
            context.read<SettingsBloc>().add(
              SettingsSipTraceEvent(enabled: enabled),
            );
          },
          value: context.read<SettingsBloc>().state.sipTraceEnabled,
        ),
        _CallContextField(
          value: context.read<SettingsBloc>().state.callContext,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            StringsMts.restartRequiredNote,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ),
        DropdownMenuStyled(
          labelText: StringsMts.logLevelLabel,
          onChanged: (String value) {
            try {
              context.read<SettingsBloc>().add(
                SettingsLogLevelEvent(
                  logLevel: LogLevel.values.firstWhere(
                    (e) => e.name.toUpperCase() == value,
                  ),
                ),
              );
            } catch (e) {
              log("settings: wrong conversion from string to LogLevel");
            }
          },
          value: context.read<SettingsBloc>().state.logLevel.name.toUpperCase(),
          items: const [
            LogLevel.trace,
            LogLevel.debug,
            LogLevel.info,
            LogLevel.warning,
            LogLevel.error,
          ].map((e) => e.name.toUpperCase()).toList(),
        ),
        SwitchStyled(
          labelText: StringsMts.notifyInForegroundSwitchLabel,
          onChanged: (bool enabled) {
            context.read<SettingsBloc>().add(
              SettingsNotifyInForegroundEvent(enabled: enabled),
            );
          },
          value: context.read<SettingsBloc>().state.notifyInForegroundEnabled,
        ),
        Visibility(
          visible: Platform.isAndroid,
          child: SwitchStyled(
            labelText: StringsMts.callStyleNotificationsSwitchLabel,
            onChanged: (bool enabled) {
              context.read<SettingsBloc>().add(
                SettingsCallStyleEvent(enabled: enabled),
              );
            },
            value: context
                .read<SettingsBloc>()
                .state
                .callStyleNotificationsEnabled,
          ),
        ),
      ],
    );
  }

  Widget _versionInfoLabel({
    required BuildContext context,
    required String? sdkVersionDescriprion,
  }) {
    return Row(
      children: [
        Builder(
          builder: (BuildContext context) {
            if (sdkVersionDescriprion == null) {
              return Container();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${sdkVersionDescriprion}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'mtswide',
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _sendLogsButton({required BuildContext context}) {
    return Row(
      children: [
        FutureBuilder<String>(
          future: _getPackageName(),
          builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
            if (!snapshot.hasData) {
              return Container();
            }
            return Text(
              '${snapshot.data}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'mtswide',
                fontWeight: FontWeight.w400,
                fontSize: 12,
                color: Colors.grey,
              ),
            );
          },
        ),
        const Spacer(),
        Builder(
          builder: (BuildContext context) {
            return TextButton(
              style: TextButton.styleFrom(
                backgroundColor: Colors.transparent,
                side: BorderSide.none,
              ),
              onPressed: () {
                var event = ShareLogsEvent(context: context);
                context.read<SettingsBloc>().add(event);
              },
              onLongPress: () => _confirmClearLogs(context),
              child: const Text(
                StringsMts.settingsSendLogs,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w400, fontSize: 16),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<String> _getPackageName() async {
    final info = await PackageInfo.fromPlatform();
    return info.packageName;
  }

  Future<void> _confirmClearLogs(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ColorsMts.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Clear logs'),
        content: const Text('Do you want to remove old log files?'),
        actions: [
          TextButton(
            style: _dialogSecondaryActionStyle,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: _dialogPrimaryActionStyle,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<SettingsBloc>().add(ClearLogsEvent());
    }
  }

  Future<void> _changeTelecomMode(
    BuildContext context,
    AndroidTelecomIntegrationMode mode,
  ) async {
    final bloc = context.read<SettingsBloc>();
    _telecomModeController.text = bloc.state.telecomIntegrationMode.name;
    if (_telecomModePending) return;

    setState(() => _telecomModePending = true);
    try {
      final event = SettingsTelecomModeEvent(mode: mode);
      bloc.add(event);
      await event.completion.future;
    } catch (error, stackTrace) {
      log(
        'settings: failed to change Telecom integration to ${mode.name}',
        error: error,
        stackTrace: stackTrace,
      );
      if (context.mounted) {
        final message =
            error is PlatformException && error.code == 'permission_denied'
            ? 'Allow Phone permission to enable Telecom integration.'
            : 'Could not change Telecom integration.';
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(message)));
      }
      return;
    } finally {
      if (mounted) setState(() => _telecomModePending = false);
    }

    if (context.mounted &&
        mode == AndroidTelecomIntegrationMode.systemManagedService) {
      await _promptPhoneAccountSettings(context);
    }
  }

  /// Same flow as react-native-voice-example's promptPhoneAccountSettings:
  /// system-managed calls work only after the app's phone account is enabled.
  Future<void> _promptPhoneAccountSettings(BuildContext context) async {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ColorsMts.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(StringsMts.phoneAccountRequiredTitle),
        content: const Text(StringsMts.phoneAccountRequiredMessage),
        actions: [
          TextButton(
            style: _dialogSecondaryActionStyle,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(StringsMts.laterButton),
          ),
          TextButton(
            style: _dialogPrimaryActionStyle,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(StringsMts.openSettingsButton),
          ),
        ],
      ),
    );
    if (openSettings == true) {
      try {
        await const MethodChannel(
          'flutter_voice_example/system',
        ).invokeMethod<void>('openPhoneAccountSettings');
      } catch (error) {
        log('settings: failed to open phone account settings: $error');
      }
    }
  }
} // class Settings

class _CallContextField extends StatefulWidget {
  final String value;

  const _CallContextField({required this.value});

  @override
  State<_CallContextField> createState() => _CallContextFieldState();
}

class _CallContextFieldState extends State<_CallContextField> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_CallContextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        _controller.text == oldWidget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: _controller,
        inputFormatters: [
          FilteringTextInputFormatter.deny(RegExp(r'[\x00-\x1f\x7f]')),
        ],
        decoration: const InputDecoration(
          labelText: 'Call context',
          border: OutlineInputBorder(),
        ),
        onChanged: (value) => context.read<SettingsBloc>().add(
          SettingsCallContextEvent(callContext: value),
        ),
      ),
    );
  }
}
