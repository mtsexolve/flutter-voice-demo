part of 'call_bloc.dart';

abstract class Event {}

abstract class ScreenEvent
    implements ScreenEventHandler<CallScreenState>, Event {}

class UnMuteScreenEvent extends ScreenEvent {
  @override
  Emitter<CallScreenState>? emitter;
  final CallScreenState state;
  final String callId;
  UnMuteScreenEvent({required this.callId, required this.state});

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log("call_event: UnmuteScreenEvent: callId: $callId");
    emitter!(
      CallScreenState.copy(
        copied: state,
        calls: state.calls.map<CallItemState>((item) {
          return callId == item.callId
              ? CallItemState.copy(copied: item, muted: !item.muted)
              : CallItemState.copy(copied: item);
        }).toList(),
      ),
    );
    TelecomManager().unmute(callId: callId);
  }
}

class MuteScreenEvent extends ScreenEvent {
  @override
  Emitter<CallScreenState>? emitter;
  final CallScreenState state;
  final String callId;
  MuteScreenEvent({required this.callId, required this.state});

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log("call_event: MuteScreenEvent: callId: $callId");
    emitter!(
      CallScreenState.copy(
        copied: state,
        calls: state.calls.map<CallItemState>((item) {
          return callId == item.callId
              ? CallItemState.copy(copied: item, muted: !item.muted)
              : CallItemState.copy(copied: item);
        }).toList(),
      ),
    );
    TelecomManager().mute(callId: callId);
  }
}

class DtmfKeyboardKeyPressedEvent extends ScreenEvent {
  CallScreenState state;
  @override
  Emitter<CallScreenState>? emitter;
  final String sequence;
  final String callId;
  DtmfKeyboardKeyPressedEvent({
    required this.callId,
    required this.sequence,
    required this.state,
  });

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log("call_event: DtmfScreenEvent: callId: $callId");
    emitter!(
      CallScreenState.copy(
        copied: state,
        enteredDtmfSequence: state.enteredDtmfSequence + sequence,
      ),
    );
    TelecomManager().sendDtmf(callId: callId, sequence: sequence);
  }
}

class CallScreenViewChangedEvent extends Event {
  final CallScreenView callScreenView;
  final String? transferCallId;

  CallScreenViewChangedEvent({required this.callScreenView})
    : assert(callScreenView != CallScreenView.transfer),
      transferCallId = null;

  CallScreenViewChangedEvent.transfer({required String callId})
    : callScreenView = CallScreenView.transfer,
      transferCallId = callId;
}

class LoadChangedAudioRoutes extends Event {}

class AudioRouteChangedScreenEvent extends ScreenEvent {
  @override
  Emitter<CallScreenState>? emitter;
  final CallScreenState state;
  final String name;
  AudioRouteChangedScreenEvent({required this.state, required this.name});

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log(
      "call_event: AudioRouteChangedScreenEvent: emitter = ${emitter.hashCode}",
    );
    if (state.audioRoutes != null) {
      final index = state.audioRoutes!.indexWhere(
        (audioRouteData) => audioRouteData.name == name,
      );
      if (index >= 0) {
        TelecomManager().setAudioRoute(
          audioRouteData: state.audioRoutes![index],
        );
      }
    }
  }
}

class TerminateScreenEvent extends ScreenEvent {
  @override
  Emitter<CallScreenState>? emitter;
  final String callId;
  TerminateScreenEvent({required this.callId});

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log("call_event: TerminateScreenEvent: callId: $callId");
    TelecomManager().terminate(callId: callId);
  }
}

class HoldScreenEvent extends ScreenEvent {
  @override
  Emitter<CallScreenState>? emitter;
  final String callId;
  HoldScreenEvent({required this.callId});

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log("call_event: HoldScreenEvent: callId: $callId");
    TelecomManager().hold(callId: callId);
  }
}

class ResumeScreenEvent extends ScreenEvent {
  @override
  Emitter<CallScreenState>? emitter;
  final String callId;
  ResumeScreenEvent({required this.callId});

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log("call_event: ResumeScreenEvent: callId: $callId");
    TelecomManager().resume(callId: callId);
  }
}

class AcceptScreenEvent extends ScreenEvent {
  @override
  Emitter<CallScreenState>? emitter;
  final String callId;
  AcceptScreenEvent({required this.callId});

  @override
  setEmitter(Emitter<CallScreenState> emitter) {
    this.emitter = emitter;
  }

  @override
  handle() {
    log("call_event: AcceptScreenEvent: callId: $callId");
    TelecomManager().accept(callId: callId);
  }
}

class _TimerScreenEvent extends Event {}

class TelecomEvent implements Event {
  final CallEvent event;
  TelecomEvent({required this.event}) {
    log('TelecomEvent emerged: Event $event for ${event.call.toString()}');
  }
}

class DisplayNameResolvedEvent implements Event {
  final String callId;
  final String displayName;

  DisplayNameResolvedEvent({required this.callId, required this.displayName});
}

class SwitchConferenceLineEvent extends Event {
  final String? callId;
  SwitchConferenceLineEvent({this.callId});
}
