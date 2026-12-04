import '../../core/telecom/conference_controls.dart';
import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:exolve_voice_sdk/call/call.dart';
import 'package:exolve_voice_sdk/call/call_statistics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:exolve_voice_sdk/call/call_state.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';
import 'package:flutter_native_contact_picker/model/contact.dart';
import 'package:flutter_voice_example/core/common_ui/event_handler.dart';
import 'package:flutter_voice_example/core/contacts/contact_name_service.dart';
import 'package:flutter_voice_example/core/telecom/telecom_manager.dart';
import 'package:flutter_voice_example/core/telecom/telecom_manager_interface.dart';
import 'package:flutter_voice_example/features/utils/call_mapper.dart';
import 'package:exolve_voice_sdk/communicator/audioroute/audioroute.dart';
import 'package:exolve_voice_sdk/communicator/audioroute/audioroute_event.dart';
import 'package:exolve_voice_sdk/call/call_event.dart';
import 'package:permission_handler/permission_handler.dart';

part 'call_event.dart';
part 'call_state.dart';

class CallBloc extends Bloc<Event, CallScreenState> {
  final ITelecomManager telecomManager;
  StreamSubscription<CallEvent>? _eventSubscription;
  StreamSubscription<AudioRouteEvent>? _audioRouteEventSubscription;
  Timer? _everySecond;
  bool _refreshingCallMetrics = false;
  final Set<String> _displayNameRequests = {};
  late final ConferenceControls _conferenceControls;

  CallBloc({required this.telecomManager})
    : super(
        CallScreenState(
          [
            ...telecomManager.getCalls().map(
              (element) => CallMapper.toPresenter(mappied: element),
            ),
          ],
          audioRoutes: null,
          callScreenView: CallScreenView.call,
          enteredDtmfSequence: "",
        ),
      ) {
    _conferenceControls = ConferenceControls(telecomManager);
    on<SwitchConferenceLineEvent>((event, emit) async {
      if (state.isSwitching) {
        return;
      }
      emit(
        CallScreenState.copy(copied: state, isSwitching: true, switchError: ''),
      );
      log(
        'CallBloc: switch conference line target=${event.callId ?? "conference"}',
      );
      try {
        await _conferenceControls.switchLine(event.callId);
      } catch (error, stack) {
        log(
          'CallBloc: switch conference line failed',
          error: error,
          stackTrace: stack,
        );
        if (!emit.isDone) {
          emit(
            CallScreenState.copy(
              copied: state,
              switchError: error is StateError
                  ? error.message.toString()
                  : 'Could not switch calls. Please try again.',
            ),
          );
        }
      } finally {
        if (!emit.isDone) {
          emit(CallScreenState.copy(copied: state, isSwitching: false));
        }
      }
    });
    on<ScreenEvent>((event, emit) async {
      event.setEmitter(emit);
      await event.handle();
    });
    on<CallScreenViewChangedEvent>((event, emit) {
      final transferCallId = event.transferCallId;
      if (transferCallId != null &&
          !state.calls.any(
            (call) =>
                call.callId == transferCallId &&
                call.callState == CallState.connected,
          )) {
        return;
      }
      emit(
        CallScreenState.copy(
          copied: state,
          callScreenView: event.callScreenView,
          transferCallId: transferCallId,
          enteredDtmfSequence: '',
        ),
      );
    });
    on<_TimerScreenEvent>(_refreshCallMetrics);
    on<TelecomEvent>((event, emit) {
      final previousTarget = state.controlTargets.firstOrNull;
      _onTelecomEvent(event.event, emit);
      if (previousTarget != null &&
          !previousTarget.isInConference &&
          !state.calls.any((call) => call.callId == previousTarget.callId) &&
          state.conferenceCalls.isNotEmpty &&
          !state.calls.any(
            (call) =>
                !call.isInConference &&
                (call.callState == CallState.connected ||
                    call.callState == CallState.connectionLost ||
                    (call.callState == CallState.newCall &&
                        call.isOutDirection)),
          )) {
        add(SwitchConferenceLineEvent());
      }
      if (event.event is! CallDisconnectedEvent &&
          event.event is! CallErrorEvent) {
        unawaited(_resolveDisplayName(event.event.call));
      }
    });
    on<DisplayNameResolvedEvent>((event, emit) {
      if (!state.calls.any((call) => call.callId == event.callId)) return;
      final calls = state.calls
          .map(
            (call) => call.callId == event.callId
                ? CallItemState.copy(
                    copied: call,
                    displayName: event.displayName,
                  )
                : call,
          )
          .toList();
      emit(CallScreenState.copy(copied: state, calls: calls));
    });

    var isAudioRoutesFirstAppeared = true;

    on<LoadChangedAudioRoutes>((event, emit) async {
      final audioRoutes = await telecomManager.getAudioRoutes();

      if ((audioRoutes?.isNotEmpty ?? false) && isAudioRoutesFirstAppeared) {
        var bluetoohAudioRoutes = audioRoutes!.where(
          (audioRouteData) => audioRouteData.route == AudioRoute.bluetooth,
        );
        if (bluetoohAudioRoutes.isNotEmpty) {
          final isBluetoothDisabled = bluetoohAudioRoutes.every(
            (audioRouteData) => audioRouteData.isActive == false,
          );
          if (isBluetoothDisabled) {
            TelecomManager().setAudioRoute(
              audioRouteData: bluetoohAudioRoutes.first,
            );
          }
        }
        isAudioRoutesFirstAppeared = false;
      }

      emit(CallScreenState.copy(copied: state, audioRoutes: audioRoutes));
    });

    _eventSubscription = telecomManager.subscribeOnCallEvents()?.listen((
      event,
    ) {
      add(TelecomEvent(event: event));
    });
    _audioRouteEventSubscription = telecomManager
        .subscribeOnAudioRouteEvents()
        ?.listen((event) {
          log("call_bloc: subscribeOnAudioRouteEvents");
          if (event is AudioRouteChangedEvent) {
            for (var i = 0; i < event.routes.length; i++) {
              log(
                'call_bloc: subscribeOnAudioRouteEvents: ${event.routes[i].route} ${event.routes[i].name} ${event.routes[i].isActive}',
              );
            }
            add(LoadChangedAudioRoutes());
          }
        });

    add(LoadChangedAudioRoutes());
    for (final call in telecomManager.getCalls()) {
      unawaited(_resolveDisplayName(call));
    }

    _everySecond = Timer.periodic(Duration(seconds: 1), (Timer t) {
      add(_TimerScreenEvent());

      if (state.audioRoutes?.isEmpty ?? true) {
        add(LoadChangedAudioRoutes());
      }
    });
  }

  Future<void> _refreshCallMetrics(
    _TimerScreenEvent event,
    Emitter<CallScreenState> emit,
  ) async {
    if (_refreshingCallMetrics || state.calls.isEmpty) return;

    _refreshingCallMetrics = true;
    try {
      final callDurations = <String, int>{};
      final qualityRatings = <String, double>{};
      await Future.wait(
        telecomManager.getCalls().map((call) async {
          final callId = call.id;
          if (callId == null) return;

          if (call.connectedAt != null) {
            try {
              final duration = await call.duration();
              if (duration != null) callDurations[callId] = duration;
            } catch (error) {
              log('CallBloc: duration lookup failed for $callId', error: error);
            }
          }

          try {
            final CallStatistics? stats = await call.getStatistics();
            if (stats == null) return;
            qualityRatings[callId] = stats.currentRating;
            log(
              'CallBloc: call $callId statistics. '
              'maxRating = ${stats.maxRating} '
              'minRating = ${stats.minRating} '
              'averageRating = ${stats.averageRating} '
              'currentRating = ${stats.currentRating} '
              'sentPackets = ${stats.sentPackets} '
              'receivedPackets = ${stats.receivedPackets} '
              'lostPackets = ${stats.lostPackets}',
            );
          } catch (error) {
            log('CallBloc: statistics lookup failed for $callId', error: error);
          }
        }),
      );

      if (emit.isDone || state.calls.isEmpty) return;
      final currentState = state;
      emit(
        CallScreenState.copy(
          copied: currentState,
          calls: currentState.calls
              .map(
                (call) => CallItemState.copy(
                  copied: call,
                  durationSeconds: callDurations[call.callId],
                  qualityRating: qualityRatings[call.callId],
                ),
              )
              .toList(),
        ),
      );
    } finally {
      _refreshingCallMetrics = false;
    }
  }

  Future<void> _resolveDisplayName(Call call) async {
    final callId = call.id;
    final number = call.number;
    if (callId == null ||
        number == null ||
        _displayNameRequests.contains(callId)) {
      return;
    }

    final callIndex = state.calls.indexWhere((item) => item.callId == callId);
    if (callIndex != -1 && state.calls[callIndex].displayName.isNotEmpty) {
      return;
    }

    _displayNameRequests.add(callId);
    try {
      final displayName = await lookupContactName(number);
      if (!isClosed &&
          displayName != null &&
          displayName.isNotEmpty &&
          state.calls.any((item) => item.callId == callId)) {
        add(DisplayNameResolvedEvent(callId: callId, displayName: displayName));
      }
    } catch (error) {
      log('CallBloc: contact lookup failed: $error');
    } finally {
      _displayNameRequests.remove(callId);
    }
  }

  _onTelecomEvent(CallEvent event, Emitter emitter) {
    final controlCallId =
        state.transferCallId ?? state.controlTargets.firstOrNull?.callId;
    final resetControls =
        event is CallNewEvent ||
        (event.call.id == controlCallId &&
            (event is CallDisconnectedEvent ||
                (event is CallErrorEvent && state.transferCallId != null)));
    emitter(
      CallScreenState.copy(
        copied: state,
        audioRoutes: state.audioRoutes,
        calls: _updateCallsList(event),
        callScreenView: resetControls ? CallScreenView.call : null,
        enteredDtmfSequence: resetControls ? '' : null,
      ),
    );
    if (event is CallConferenceEvent) {
      log(
        'CallBloc: CallConferenceEvent isInConference=${event.call.isInConference}, '
        'participants=${state.conferenceCalls.length}',
      );
    }
    log(
      'call_bloc: onTelecomEvent: after emit: state.list =${state.calls} emitter=${emitter.hashCode}',
    );
  }

  List<CallItemState> _updateCallsList(CallEvent event) {
    final newList = List<CallItemState>.from(state.calls);
    if (event is CallDisconnectedEvent || event is CallErrorEvent) {
      newList.removeWhere((element) => element.callId == event.call.id);
    } else {
      final replaceableIndex = state.calls.indexWhere(
        (element) => element.callId == event.call.id,
      );
      if (replaceableIndex != -1) {
        newList[replaceableIndex] = CallMapper.toPresenter(
          mappied: event.call,
          oldState: newList[replaceableIndex],
        );
      } else {
        newList.add(CallMapper.toPresenter(mappied: event.call));
      }
    }
    log(
      'call_bloc: onTelecomEvent: updateCallsList: after update ${newList.toString()}',
    );
    return newList;
  }

  @override
  Future<void> close() {
    _conferenceControls.dispose();
    _eventSubscription?.cancel();
    _audioRouteEventSubscription?.cancel();
    _everySecond?.cancel();
    log('close hash = ${super.hashCode}');
    return super.close();
  }
}
