import 'dart:developer';
import 'dart:io';

import 'package:exolve_voice_sdk/communicator/configuration.dart';
import 'package:exolve_voice_sdk/communicator/credentials_provider.dart';
import 'package:exolve_voice_sdk/application_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter_voice_example/core/contacts/contact_name_service.dart';
import 'package:flutter_voice_example/core/telecom/telecom_manager.dart';
import 'package:flutter_voice_example/features/dialer/dialer_bloc_manager.dart';
import 'package:flutter_voice_example/features/settings/settings_bloc.dart';
import 'package:flutter_voice_example/features/account/account_bloc.dart';
import 'package:flutter_voice_example/features/selector/selector_bloc.dart';
import 'constants/colors_mts.dart';
import 'constants/ringtone.dart';
import 'constants/strings_mts.dart';
import 'features/bottom_navigation/bottom_navigation_bloc.dart';
import 'features/call/call_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_voice_example/features/selector/selector.dart';
import 'package:provider/provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_voice_example/core/notification/notification_service.dart';
import 'package:flutter_voice_example/core/store/account_repository.dart';
import 'package:flutter_voice_example/features/utils/request_permission.dart';

@pragma('vm:entry-point')
void requestPasswordForAccount() async {
  WidgetsFlutterBinding.ensureInitialized();
  log('requestPasswordForAccount');
  subscribeContactNameRequests();

  final provider = CredentialsProvider();
  final accountName = await provider.accountName();

  final account = await AccountRepository.getAccount();

  if (account != null &&
      account.login != null &&
      account.login == accountName &&
      account.password?.isNotEmpty == true) {
    provider.providePassword(account.password!);
  } else {
    provider.cancel();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  subscribeContactNameRequests();

  if (await Permission.notification.isDenied) {
    await Permission.notification.request();
  }
  if (await Permission.microphone.isDenied) {
    await Permission.microphone.request();
  }
  if (Platform.isAndroid && await Permission.phone.isDenied) {
    await Permission.phone.request();
  }

  final DarwinInitializationSettings initializationSettingsDarwin =
      DarwinInitializationSettings(
        requestSoundPermission: false,
        requestBadgePermission: false,
        requestAlertPermission: false,
      );

  final AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('app_icon');

  final InitializationSettings initializationSettings = InitializationSettings(
    iOS: initializationSettingsDarwin,
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse:
        (NotificationResponse notificationResponse) {},
  );

  final bool? result = await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >()
      ?.requestPermissions(alert: true, badge: true, sound: true);

  try {
    final settings = await TelecomManager().getSettings();
    log("main: App settings loaded");
    if (settings.isDetectLocationEnabled) {
      await requestPermission(Permission.locationWhenInUse);
    }
    await TelecomManager().initializeCallClient(
      configuration: Configuration(
        logConfiguration: LogConfiguration(logLevel: settings.logLevel),
        enableSipTrace: settings.sipTraceEnabled,
        enableNotifications: true,
        enableSecureConnection: false,
        enableDetectLocation: settings.isDetectLocationEnabled,
        androidTelecomIntegrationMode: settings.telecomIntegrationMode,
        notifyInForeground: settings.notifyInForegroundEnabled,
        callKitConfiguration: CallKitConfiguration(
          includeInRecents: true,
          dtmfEnabled: false,
        ),
        androidNotificationConfiguration: AndroidNotificationConfiguration(
          enableRingtone: settings.isRingtoneEnabled,
          ringtoneUri: androidCustomRingtoneUri,
          preferredCallStyleNotifications:
              settings.callStyleNotificationsEnabled,
        ),
      ),
      mode: settings.registrationMode,
      state: ApplicationState.foreground,
    );
  } catch (error, stackTrace) {
    log('main: SDK startup failed', error: error, stackTrace: stackTrace);
    final message = error is PlatformException
        ? error.message ?? error.code
        : error.toString();
    runApp(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Communicator initialization failed: $message',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final connectionStatus = "Status";
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return _homeScreenScaffold(context);
  }

  Widget _homeScreenScaffold(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        scaffoldBackgroundColor: ColorsMts.white,
        textTheme: const TextTheme(
          titleSmall: TextStyle(
            color: ColorsMts.mtsTextGrey,
            fontFamily: 'mtscompact',
            fontWeight: FontWeight.w300,
            fontSize: 14,
          ),
          titleLarge: TextStyle(
            color: ColorsMts.black,
            fontFamily: 'mtscompact',
            fontWeight: FontWeight.w500,
            fontSize: 17,
          ),
          titleMedium: TextStyle(
            color: ColorsMts.black,
            fontFamily: 'mtscompact',
            fontWeight: FontWeight.w400,
            fontSize: 17,
          ),
          bodyMedium: TextStyle(
            color: ColorsMts.black,
            fontFamily: 'mtscompact',
            fontWeight: FontWeight.w300,
            fontSize: 17,
          ),
        ),

        textButtonTheme: TextButtonThemeData(
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.all(ColorsMts.mtsRed),
            textStyle: WidgetStateProperty.all(
              const TextStyle(
                color: ColorsMts.white,
                fontFamily: 'mtscompact',
                fontWeight: FontWeight.w700,
              ),
            ),
            shape: WidgetStateProperty.all<RoundedRectangleBorder>(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
                side: const BorderSide(color: Colors.red),
              ),
            ),
          ),
        ),
      ),
      home: MultiProvider(
        providers: [
          Provider<SettingsBloc>(
            create: (_) => SettingsBloc(telecomManager: TelecomManager()),
          ),
          Provider<AccountBloc>(
            create: (context) => AccountBloc(
              telecomManager: TelecomManager(),
              showRegistrationError: (message) =>
                  _showRegistrationError(context, message),
            ),
          ),
          Provider<DialerBlocManager>(
            create: (_) => DialerBlocManager(),
            dispose: (_, manager) => manager.dispose(),
          ),
          Provider<SelectorBloc>(
            create: (_) => SelectorBloc(telecomManager: TelecomManager()),
          ),
          Provider<CallBloc>(
            create: (_) => CallBloc(telecomManager: TelecomManager()),
          ),
          Provider<BottomNavigationBloc>(create: (_) => BottomNavigationBloc()),
        ],
        child: _homeScreenBody(context),
      ),
    );
  }

  void _showRegistrationError(BuildContext context, String message) {
    if (!context.mounted) return;

    FToast()
        .init(context)
        .showToast(
          gravity: ToastGravity.CENTER,
          toastDuration: Duration(seconds: Platform.isIOS ? 3 : 2),
          ignorePointer: true,
          child: Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black, fontSize: 14),
              ),
            ),
          ),
        );
  }

  Widget _homeScreenBody(BuildContext context) {
    return Scaffold(
      appBar: _appBar(context),
      resizeToAvoidBottomInset: false,
      body: const SafeArea(child: SelectorView()),
    );
  }

  PreferredSizeWidget _appBar(BuildContext context) {
    return AppBar(
      elevation: 1,
      title: BlocBuilder<SelectorBloc, SelectorState>(
        builder: (context, state) {
          if (state.hasOngoingCall &&
              state.selectorOverride == SelectorOverride.dialer) {
            return Align(
              alignment: Alignment.center,
              child: TextButton(
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.all(Colors.transparent),
                  side: WidgetStateProperty.all(BorderSide.none),
                  overlayColor: WidgetStateProperty.all(ColorsMts.mtsBgGrey),
                ),
                onPressed: () {
                  context.read<SelectorBloc>().add(
                    const BackToCallScreenEvent(),
                  );
                },
                child: Text(
                  StringsMts.dialerBackToCall,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            );
          } else {
            return BlocBuilder<AccountBloc, AccountState>(
              builder: (context, state) {
                return Text(
                  "Registration state: ${state.registrationState.toString().split(".").last.replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (match) {
                    return '${match.group(1)} ${match.group(2)}';
                  }).toLowerCase()}",
                  style: Theme.of(context).textTheme.titleMedium,
                );
              },
            );
          }
        },
      ),
      centerTitle: false,
      backgroundColor: ColorsMts.white,
    );
  }
}
