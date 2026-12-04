import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:math' as math;
import 'package:exolve_voice_sdk/call/call_disconnect_reason.dart';
import 'package:exolve_voice_sdk/call/call_event.dart';
import 'package:exolve_voice_sdk/call/call_state.dart';
import 'package:exolve_voice_sdk/communicator/call_client.dart';
import 'package:exolve_voice_sdk/communicator/configuration.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_event.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_state.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_mode.dart';
import 'package:exolve_voice_sdk/application_state.dart';
import 'package:exolve_voice_sdk/communicator/audioroute/audioroute.dart';
import 'package:exolve_voice_sdk/communicator/audioroute/audioroute_event.dart';
import 'package:exolve_voice_sdk/communicator/version_info.dart';
import 'package:exolve_voice_sdk/call/call_statistics.dart';
import 'package:flutter_voice_example/core/contacts/contact_name_service.dart';
import 'package:flutter_voice_example/core/store/settings_repository.dart';
import 'package:flutter_voice_example/core/telecom/telecom_manager_interface.dart';
import 'package:flutter_voice_example/core/store/account_repository.dart';
import 'package:exolve_voice_sdk/call/call.dart';

import 'package:flutter_voice_example/core/notification/notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/account.dart';
import '../models/settings.dart';

class TelecomManager implements ITelecomManager {
  static const maxConferenceSize = 5;
  final CallClient callClient = CallClient();
  final StreamController<CallEvent> _callStreamController =
      StreamController<CallEvent>();
  final StreamController<RegistrationEvent> _registrationStreamController =
      StreamController<RegistrationEvent>();
  final StreamController<String> _pushTokenStreamController =
      StreamController<String>();
  final StreamController<AudioRouteEvent> _audioRouteStreamController =
      StreamController<AudioRouteEvent>();
  Stream<CallEvent>? _callsStream;
  Stream<RegistrationEvent>? _registrationStream;
  Stream<String>? _pushTokenStream;
  Stream<AudioRouteEvent>? _audioRoutesStream;
  final List<Call> _calls = [];
  StreamSubscription<CallEvent>? callsSubscription;
  StreamSubscription<RegistrationEvent>? registrationSubscription;
  StreamSubscription<String>? pushTokenSubscription;
  StreamSubscription<AudioRouteEvent>? audioRoutesSubscription;

  static final TelecomManager _instance = TelecomManager.initial();
  factory TelecomManager() {
    return _instance;
  }

  TelecomManager.initial() {
    log('TelecomManager: initial, callsSubscription = $callsSubscription');
    configureSubscriptionOnCallsEvents();
    configureSubscriptionOnRegistrationEvents();
    configureSubscriptionOnPushTokenEvents();
    configureSubscriptionOnAudioRoutesEvents();
  }

  void configureSubscriptionOnRegistrationEvents() {
    registrationSubscription ??= callClient.subscribeOnRegistrationEvents().listen((
      event,
    ) {
      log(
        'TelecomManager: configure Subscription On Registration Events: listen: receive event = $event',
      );
      _registrationStreamController.sink.add(event);
    });
    _registrationStream ??= _registrationStreamController.stream
        .asBroadcastStream();
  }

  void configureSubscriptionOnPushTokenEvents() {
    pushTokenSubscription ??= callClient.subscribeOnPushTokenEvents().listen((
      token,
    ) {
      log('TelecomManager: token changed: $token');
      _pushTokenStreamController.sink.add(token);
    });
    _pushTokenStream ??= _pushTokenStreamController.stream.asBroadcastStream();
  }

  void configureSubscriptionOnCallsEvents() {
    callsSubscription ??= callClient.subscribeOnCallEvents().listen((event) {
      log(
        'TelecomManager: configureSubscriptionOnCallsEvents: listen: receive event = $event'
        ' id = ${event.call.id} with call state = ${event.call.callState}',
      );
      handleCallEvent(event);
      _callStreamController.sink.add(event);
    });
    _callsStream ??= _callStreamController.stream.asBroadcastStream();
  }

  void configureSubscriptionOnAudioRoutesEvents() {
    audioRoutesSubscription ??= callClient.subscribeOnAudioRouteEvents().listen((
      event,
    ) {
      log(
        'TelecomManager: configureSubscriptionOnAudioRoutesEvents: listen: receive event = $event',
      );
      _audioRouteStreamController.sink.add(event);
    });
    _audioRoutesStream ??= _audioRouteStreamController.stream
        .asBroadcastStream();
  }

  @override
  List<Call> getCalls() {
    log('TelecomManager:  getCalls = ${List.unmodifiable(_calls)}');
    return List.unmodifiable(_calls);
  }

  @override
  Future<void> initializeCallClient({
    required Configuration configuration,
    required RegistrationMode mode,
    required ApplicationState state,
  }) async {
    log('TelecomManager: initializeCallClient: configuration = $configuration');
    await callClient.initializeCallClient(
      configuration: configuration,
      mode: mode,
      state: state,
    );
    final calls = await callClient.getCallList();
    calls?.forEach((element) {
      updateCallList(call: element);
    });
    log('TelecomManager: initializeCallClient: getCallList = $calls');
  }

  @override
  Future<VersionInfo> getVersionInfo() async {
    log('TelecomManager: getVersionInfo');
    return callClient.getVersionInfo();
  }

  @override
  Future<void> setAccount({required Account account}) async {
    log('TelecomManager: setAccount login ${account.login}');
    await clearAccount();
    await callClient.setAccount(
      login: account.login ?? "",
      password: account.password ?? "",
    );
  }

  @override
  Future<void> clearAccount() async {
    log('TelecomManager: clearAccount');
    callClient.clearAccount();
  }

  @override
  Future<void> makeCall({required String number}) {
    log('TelecomManager: makeCall to number = $number');
    return callClient.makeCall(number: number);
  }

  @override
  Future<void> makeCallWithExtraContext({
    required String number,
    required String extraContext,
  }) {
    log(
      'TelecomManager: makeCallWithExtraContext to number = $number with extraContext = $extraContext',
    );
    return callClient.makeCallWithExtraContext(
      number: number,
      extraContext: extraContext,
    );
  }

  @override
  Future<void> makeCallWithAccount({
    required String number,
    required String user,
    required String password,
  }) {
    log('TelecomManager: makeCallWithAccount to number = $number');
    return callClient.makeCallWithAccount(
      number: number,
      user: user,
      password: password,
    );
  }

  @override
  Future<void> makeCallWithAccountAndExtraContext({
    required String number,
    required String extraContext,
    required String user,
    required String password,
  }) {
    log(
      'TelecomManager: makeCallWithAccountAndExtraContext to number = $number',
    );
    return callClient.makeCallWithAccountAndExtraContext(
      number: number,
      extraContext: extraContext,
      user: user,
      password: password,
    );
  }

  @override
  Stream<RegistrationEvent>? subscribeOnRegistrationEvents() {
    log('TelecomManager: subscribeOnRegistrationEvents');
    return _registrationStream;
  }

  @override
  Stream<String>? subscribeOnPushTokenEvents() {
    log('TelecomManager: subscribeOnPushTokenEvents');
    return _pushTokenStream;
  }

  @override
  Stream<CallEvent>? subscribeOnCallEvents() {
    log('TelecomManager: subscribeOnCallEvents');
    return _callsStream;
  }

  @override
  Stream<AudioRouteEvent>? subscribeOnAudioRouteEvents() {
    log('TelecomManager: subscribeOnAudioRouteEvents');
    return _audioRoutesStream;
  }

  Future<void> showMissedCallNotification({required Call call}) async {
    var presentation = call.formattedNumber ?? '';
    final number = call.number;
    if (number != null) {
      try {
        final displayName = await lookupContactName(number);
        if (displayName != null && displayName.isNotEmpty) {
          presentation = displayName;
        }
      } catch (error) {
        log('TelecomManager: missed call contact lookup failed: $error');
      }
    }

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        );

    const NotificationDetails notificationDetails = NotificationDetails(
      iOS: iOSPlatformChannelSpecifics,
    );
    await flutterLocalNotificationsPlugin.show(
      math.Random().nextInt(1000000000),
      'Missed call',
      'Missed call from $presentation',
      notificationDetails,
    );
  }

  void handleCallEvent(CallEvent event) {
    if (event is CallErrorEvent) {
      log('TelecomManager: handleCallEvent: error');
      removeCallFromList(call: event.call);
      return;
    }

    if (event is CallDisconnectedEvent) {
      log(
        'TelecomManager: handleCallEvent: disconnected duration = ${event.duration} disconnectReason = ${event.disconnectReason}',
      );

      if (Platform.isIOS) {
        if (event.call.isOutDirection == false &&
            event.call.formattedNumber != null &&
            event.duration == 0 &&
            event.disconnectReason == CallDisconnectReason.endedByPeer) {
          showMissedCallNotification(call: event.call);
        }
      }

      removeCallFromList(call: event.call);
      return;
    }

    log('TelecomManager: handleCallEvent: $event');
    updateCallList(call: event.call);
  }

  void removeCallFromList({required Call call}) {
    _calls.removeWhere((element) => element.id == call.id);
    log(
      'TelecomManager: removeFromCallList: call ${call.id}, ${_calls.length} calls',
    );
  }

  void updateCallList({required Call call}) {
    int indexToReplace = _calls.indexWhere((item) => item.id == call.id);

    if (indexToReplace != -1) {
      log('TelecomManager: updateCallList: call is in the list ');
      _calls[indexToReplace] = call;
    } else {
      log('TelecomManager: updateCallList: call is not in the list ');
      _calls.add(call);
    }
    log(
      'TelecomManager: updateCallList: call = $call'
      ' and newList =${_calls.hashCode}, indextoReplace = $indexToReplace',
    );
  }

  @override
  Future<void> accept({required String callId}) async {
    log(
      'TelecomManager: handleCallEvent: acceptCall $callId \n'
      'position in list is ${_calls.firstWhere((element) => element.id == callId)}',
    );
    _calls.firstWhere((element) => element.id == callId).accept();
  }

  @override
  Future<void> addToConference({required String callId}) async {
    final call = _calls.where((call) => call.id == callId).firstOrNull;
    final participantCount = _calls
        .where((call) => call.isInConference == true)
        .length;
    if (call == null ||
        !_isEstablished(call) ||
        call.isInConference == true ||
        participantCount == 0 ||
        participantCount >= maxConferenceSize) {
      throw StateError('Call is no longer eligible to join the conference.');
    }
    log('TelecomManager: addToConference $callId');
    await call.addToConference();
  }

  @override
  bool canCreateConference({
    required String callId,
    required String otherCallId,
  }) {
    return _establishedPair(callId, otherCallId) != null;
  }

  @override
  Future<void> createConference({
    required String callId,
    required String otherCallId,
  }) async {
    final pair = _establishedPair(callId, otherCallId);
    if (pair == null) {
      throw StateError('Call pair is no longer eligible for a conference.');
    }
    log('TelecomManager: createConference $callId and $otherCallId');
    await pair.first.createConference(otherCallId: otherCallId);
  }

  @override
  Future<void> removeFromConference({required String callId}) async {
    final call = _calls
        .where((call) => call.id == callId && call.isInConference == true)
        .firstOrNull;
    if (call == null) {
      throw StateError('Call is no longer in the conference.');
    }
    log('TelecomManager: removeFromConference $callId');
    await call.removeFromConference();
  }

  @override
  Future<void> sendDtmf({
    required String callId,
    required String sequence,
  }) async {
    log(
      'TelecomManager: handleCallEvent: send dtmf for call $callId and sequence = $sequence \n'
      'position in list is ${_calls.firstWhere((element) => element.id == callId)}',
    );
    _calls
        .firstWhere((element) => element.id == callId)
        .sendDtmf(sequence: sequence);
  }

  @override
  Future<CallStatistics?> getStatistics({required String callId}) async {
    log('TelecomManager: handleCallEvent: get statistics for $callId \n');
    return _calls.firstWhere((element) => element.id == callId).getStatistics();
  }

  @override
  Future<void> transfer({
    required String callId,
    required String targetNumber,
  }) async {
    final call = _calls.where((call) => call.id == callId).firstOrNull;
    if (call == null || call.callState != CallState.connected) {
      throw StateError('The call is no longer available for transfer.');
    }
    log('TelecomManager: transfer $callId to $targetNumber');
    await call.transfer(targetNumber: targetNumber);
  }

  @override
  bool canTransferToCall({
    required String callId,
    required String targetCallId,
  }) {
    return _attendedTransferPair(callId, targetCallId) != null;
  }

  @override
  Future<void> transferToCall({
    required String callId,
    required String targetCallId,
  }) async {
    final pair = _attendedTransferPair(callId, targetCallId);
    if (pair == null) {
      throw StateError('Call pair is no longer eligible for transfer.');
    }
    await pair.source.transferToCall(targetCallId: pair.targetId);
  }

  ({Call source, String targetId})? _attendedTransferPair(
    String callId,
    String targetCallId,
  ) {
    final pair = _establishedPair(callId, targetCallId);
    if (pair == null) return null;

    // An incoming source can put an unroutable PSTN URI in the SIP Refer-To header.
    if (pair.first.isOutDirection == true)
      return (source: pair.first, targetId: targetCallId);
    if (pair.second.isOutDirection == true)
      return (source: pair.second, targetId: callId);
    return null;
  }

  ({Call first, Call second})? _establishedPair(
    String callId,
    String otherCallId,
  ) {
    if (callId.isEmpty ||
        otherCallId.isEmpty ||
        callId == otherCallId ||
        _calls.any((call) => call.isInConference == true)) {
      return null;
    }

    final first = _calls.where((call) => call.id == callId).firstOrNull;
    final second = _calls.where((call) => call.id == otherCallId).firstOrNull;
    if (first == null ||
        second == null ||
        !_isEstablished(first) ||
        !_isEstablished(second)) {
      return null;
    }

    return (first: first, second: second);
  }

  bool _isEstablished(Call call) =>
      call.callState == CallState.connected ||
      call.callState == CallState.onHold;

  @override
  Future<void> hold({required String callId}) async {
    log(
      'TelecomManager: handleCallEvent: hold: $callId \n'
      'position in list is ${_calls.firstWhere((element) => element.id == callId)}',
    );
    _calls.firstWhere((element) => element.id == callId).hold();
  }

  @override
  Future<void> resume({required String callId}) async {
    log(
      'TelecomManager: handleCallEvent: resume: $callId \n'
      'position in list is ${_calls.firstWhere((element) => element.id == callId)}',
    );
    _calls.firstWhere((element) => element.id == callId).resume();
  }

  @override
  Future<void> mute({required String callId}) async {
    log(
      'TelecomManager: handleCallEvent: mute: $callId \n'
      'position in list is ${_calls.firstWhere((element) => element.id == callId)}',
    );
    _calls.firstWhere((element) => element.id == callId).mute();
  }

  @override
  Future<void> unmute({required String callId}) async {
    log(
      'TelecomManager: handleCallEvent: unMute: $callId \n'
      'position in list is ${_calls.firstWhere((element) => element.id == callId)}',
    );
    _calls.firstWhere((element) => element.id == callId).unMute();
  }

  @override
  Future<void> terminate({required String callId}) async {
    log(
      'TelecomManager: handleCallEvent: terminate: $callId \n'
      'position in list is ${_calls.firstWhere((element) => element.id == callId)}',
    );
    _calls.firstWhere((element) => element.id == callId).terminate();
  }

  @override
  Future<void> setAudioRoute({required AudioRouteData audioRouteData}) async {
    log('TelecomManager: setAudioRoute: setAudioRoute: $audioRouteData');
    return callClient.setAudioRoute(audioRouteData: audioRouteData);
  }

  @override
  Future<List<AudioRouteData>?> getAudioRoutes() async {
    log('TelecomManager:  getAudioRoutes = ${callClient.getAudioRoutes()}');
    return await callClient.getAudioRoutes();
  }

  void destroy() {
    callsSubscription?.cancel();
  }

  @override
  Future<Account?> getAccount() {
    return AccountRepository.getAccount();
  }

  @override
  saveAccount(Account account) {
    AccountRepository.saveAccount(account);
  }

  @override
  Future<Settings> getSettings() {
    return SettingsRepository.getSettings();
  }

  @override
  saveSettings(Settings settings) {
    SettingsRepository.saveSettings(settings);
  }

  @override
  Future<RegistrationState> getRegistrationState() {
    return callClient.getRegistrationState();
  }
}
