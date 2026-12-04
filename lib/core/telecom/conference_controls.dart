import 'dart:async';
import 'package:exolve_voice_sdk/call/call.dart';
import 'package:exolve_voice_sdk/call/call_event.dart';
import 'package:exolve_voice_sdk/call/call_state.dart';
import 'telecom_manager_interface.dart';

/// Switch local audio without holding the other conference participants.
class ConferenceControls {
  final ITelecomManager telecom;
  void Function()? _cancelPending;
  bool _disposed = false;

  ConferenceControls(this.telecom);

  Call? _call(String id) =>
      telecom.getCalls().where((call) => call.id == id).firstOrNull;
  bool _established(Call call) =>
      call.callState == CallState.connected ||
      call.callState == CallState.onHold;
  bool _busy(Call call) =>
      call.isInConference != true &&
      (call.callState == CallState.connectionLost ||
          (call.callState == CallState.newCall && call.isOutDirection == true));

  Future<void> switchLine([String? callId]) async {
    if (_disposed) throw StateError('Switching cancelled.');
    if (callId != null) {
      if (_call(callId)?.isInConference == true)
        throw StateError('This call is now in the conference.');
      await _requestState(callId, CallState.connected);
      return;
    }
    if (!telecom.getCalls().any(
      (call) => call.isInConference == true && _established(call),
    )) {
      throw StateError('The conference is no longer available.');
    }
    if (telecom.getCalls().any(_busy)) {
      throw StateError(
        'Wait for the separate call to connect or end before switching.',
      );
    }
    for (final call in telecom.getCalls().where(
      (call) => call.isInConference != true,
    )) {
      if (call.callState == CallState.connected)
        await _requestState(call.id!, CallState.onHold);
    }
    if (telecom.getCalls().any(
      (call) =>
          _busy(call) ||
          (call.isInConference != true &&
              call.callState == CallState.connected),
    )) {
      throw StateError(
        'The separate line changed while switching. Please try again.',
      );
    }
    final participants = telecom
        .getCalls()
        .where((call) => call.isInConference == true)
        .toList();
    if (participants.isEmpty) throw StateError('The conference has ended.');
    for (final participant in participants) {
      final current = _call(participant.id!);
      if (current != null &&
          current.isInConference == true &&
          _established(current)) {
        await _requestState(current.id!, CallState.connected);
      }
    }
    if (!telecom.getCalls().any(
      (call) =>
          call.isInConference == true && call.callState == CallState.connected,
    )) {
      throw StateError('The conference is unavailable. Please try again.');
    }
  }

  Future<void> _requestState(String id, CallState target) async {
    if (_disposed) throw StateError('Switching cancelled.');
    final done = Completer<void>();
    void finish([Object? error, StackTrace? stack]) {
      if (done.isCompleted) return;
      if (error == null) {
        done.complete();
      } else {
        done.completeError(error, stack);
      }
    }

    final subscription = telecom.subscribeOnCallEvents()?.listen((event) {
      if (event.call.id != id) return;
      if (event is CallErrorEvent) {
        finish(
          StateError(
            event.message.isEmpty
                ? 'Could not switch calls. Please try again.'
                : event.message,
          ),
        );
      } else if (event is CallDisconnectedEvent) {
        finish(
          target == CallState.onHold
              ? null
              : StateError('The call ended while switching.'),
        );
      } else if ((event is CallOnHoldEvent || event is CallConnectedEvent) &&
          event.call.callState == target) {
        finish();
      }
    });
    final timer = Timer(
      const Duration(seconds: 10),
      () => finish(StateError('Switching timed out. Please try again.')),
    );
    _cancelPending = () => finish(StateError('Switching cancelled.'));
    unawaited(() async {
      try {
        final call = _call(id);
        if (call == null) {
          finish(
            target == CallState.onHold
                ? null
                : StateError('The call is no longer available.'),
          );
          return;
        }
        final alreadyInState = call.callState == target;
        if (target == CallState.onHold) {
          if (!alreadyInState) await call.hold();
        } else {
          // Connected conference legs may still be detached from local audio.
          await call.resume();
        }
        if (alreadyInState) finish();
      } catch (error, stack) {
        finish(error, stack);
      }
    }());
    try {
      await done.future;
    } finally {
      timer.cancel();
      await subscription?.cancel();
      _cancelPending = null;
    }
  }

  void dispose() {
    _disposed = true;
    _cancelPending?.call();
  }
}
