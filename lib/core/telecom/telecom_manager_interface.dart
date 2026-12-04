import 'package:exolve_voice_sdk/communicator/configuration.dart';
import 'package:exolve_voice_sdk/communicator/version_info.dart';
import 'package:exolve_voice_sdk/call/call_statistics.dart';
import 'package:exolve_voice_sdk/call/call_event.dart';
import 'package:exolve_voice_sdk/call/call.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_event.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_mode.dart';
import 'package:exolve_voice_sdk/application_state.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_state.dart';
import 'package:exolve_voice_sdk/communicator/audioroute/audioroute.dart';
import 'package:exolve_voice_sdk/communicator/audioroute/audioroute_event.dart';
import '../models/account.dart';
import '../models/settings.dart';

interface class ITelecomManager {
  Future<void> initializeCallClient({
    required Configuration configuration,
    required RegistrationMode mode,
    required ApplicationState state,
  }) async {
    throw UnimplementedError(
      'initializeCallClient() has not been implemented.',
    );
  }

  Stream<RegistrationEvent>? subscribeOnRegistrationEvents() {
    throw UnimplementedError(
      'subscribeOnRegistrationEvents() has not been implemented.',
    );
  }

  Stream<String>? subscribeOnPushTokenEvents() {
    throw UnimplementedError(
      'subscribeOnPushTokenEvents() has not been implemented.',
    );
  }

  Stream<CallEvent>? subscribeOnCallEvents() {
    throw UnimplementedError(
      'subscribeOnCallEvents() has not been implemented.',
    );
  }

  Stream<AudioRouteEvent>? subscribeOnAudioRouteEvents() {
    throw UnimplementedError(
      'subscribeOnAudioRouteEvents() has not been implemented.',
    );
  }

  Future<RegistrationState> getRegistrationState() {
    throw UnimplementedError(
      'getRegistrationState() has not been implemented.',
    );
  }

  Future<VersionInfo> getVersionInfo() async {
    throw UnimplementedError('getVersionInfo() has not been implemented.');
  }

  Future<void> setAccount({required Account account}) async {
    throw UnimplementedError('setAccount() has not been implemented.');
  }

  Future<void> clearAccount() async {
    throw UnimplementedError('clearAccount() has not been implemented.');
  }

  saveAccount(Account account) async {
    throw UnimplementedError('saveAccount() has not been implemented.');
  }

  Future<Account?> getAccount() async {
    throw UnimplementedError('getAccount() has not been implemented.');
  }

  saveSettings(Settings settings) async {
    throw UnimplementedError('saveSettings() has not been implemented.');
  }

  Future<Settings> getSettings() async {
    throw UnimplementedError('getSettings() has not been implemented.');
  }

  Future<void> makeCall({required String number}) async {
    throw UnimplementedError('makeCall() has not been implemented.');
  }

  Future<void> makeCallWithExtraContext({
    required String number,
    required String extraContext,
  }) async {
    throw UnimplementedError(
      'makeCallWithExtraContext() has not been implemented.',
    );
  }

  Future<void> makeCallWithAccount({
    required String number,
    required String user,
    required String password,
  }) async {
    throw UnimplementedError('makeCallWithAccount() has not been implemented.');
  }

  Future<void> makeCallWithAccountAndExtraContext({
    required String number,
    required String extraContext,
    required String user,
    required String password,
  }) async {
    throw UnimplementedError(
      'makeCallWithAccountAndExtraContext() has not been implemented.',
    );
  }

  Future<void> accept({required String callId}) async {
    throw UnimplementedError('accept() has not been implemented.');
  }

  Future<void> terminate({required String callId}) async {
    throw UnimplementedError('terminate() has not been implemented.');
  }

  Future<void> hold({required String callId}) async {
    throw UnimplementedError('hold() has not been implemented.');
  }

  Future<void> resume({required String callId}) async {
    throw UnimplementedError('resume() has not been implemented.');
  }

  Future<void> transfer({
    required String callId,
    required String targetNumber,
  }) async {
    throw UnimplementedError('transfer() has not been implemented.');
  }

  bool canTransferToCall({
    required String callId,
    required String targetCallId,
  }) {
    throw UnimplementedError('canTransferToCall() has not been implemented.');
  }

  Future<void> transferToCall({
    required String callId,
    required String targetCallId,
  }) async {
    throw UnimplementedError('transferToCall() has not been implemented.');
  }

  Future<void> sendDtmf({
    required String callId,
    required String sequence,
  }) async {
    throw UnimplementedError('sendDtmf() has not been implemented.');
  }

  Future<CallStatistics?> getStatistics({required String callId}) async {
    throw UnimplementedError('getStatistics() has not been implemented.');
  }

  bool canCreateConference({
    required String callId,
    required String otherCallId,
  }) {
    throw UnimplementedError('canCreateConference() has not been implemented.');
  }

  Future<void> createConference({
    required String callId,
    required String otherCallId,
  }) async {
    throw UnimplementedError('createConference() has not been implemented.');
  }

  Future<void> addToConference({required String callId}) async {
    throw UnimplementedError('addToConference() has not been implemented.');
  }

  Future<void> removeFromConference({required String callId}) async {
    throw UnimplementedError(
      'removeFromConference() has not been implemented.',
    );
  }

  Future<void> mute({required String callId}) async {
    throw UnimplementedError('mute() has not been implemented.');
  }

  Future<void> unmute({required String callId}) async {
    throw UnimplementedError('unMute() has not been implemented.');
  }

  Future<void> setAudioRoute({required AudioRouteData audioRouteData}) {
    throw UnimplementedError('setAudioRoute() has not been implemented.');
  }

  Future<List<AudioRouteData>?> getAudioRoutes() async {
    throw UnimplementedError('getAudioRoutes() has not been implemented.');
  }

  List<Call> getCalls() {
    throw UnimplementedError('getCalls() has not been implemented.');
  }
}
