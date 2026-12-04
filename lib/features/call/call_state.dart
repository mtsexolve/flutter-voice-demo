part of 'call_bloc.dart';

class CallItemState {
  final String callId;
  final String number;
  final String formattedNumber;
  final String displayName;
  final bool? active;
  final bool muted;
  final bool isOutDirection;
  final bool isInConference;
  final CallState callState;
  final DateTime? connectedAt;
  final int? durationSeconds;
  final double qualityRating;
  final String extraContext;

  const CallItemState({
    required this.callId,
    required this.number,
    required this.formattedNumber,
    required this.displayName,
    required this.active,
    required this.muted,
    required this.isOutDirection,
    required this.isInConference,
    required this.callState,
    required this.connectedAt,
    this.durationSeconds,
    required this.qualityRating,
    required this.extraContext,
  });

  String get displayPresentation =>
      displayName.isNotEmpty ? displayName : formattedNumber;

  bool get isEstablished =>
      callState == CallState.connected || callState == CallState.onHold;

  int? get displayDurationSeconds {
    final connectionTime = connectedAt;
    if (connectionTime == null) return null;
    final seconds =
        durationSeconds ?? DateTime.now().difference(connectionTime).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  CallItemState.copy({
    required CallItemState copied,
    String? callId,
    String? number,
    String? formattedNumber,
    String? displayName,
    bool? active,
    bool? muted,
    bool? isInConference,
    bool? isOutDirection,
    CallState? callState,
    int? durationSeconds,
    double? qualityRating,
    String? extraContext,
  }) : callId = callId ?? copied.callId,
       number = number ?? copied.number,
       formattedNumber = formattedNumber ?? copied.formattedNumber,
       displayName = displayName ?? copied.displayName,
       active = active ?? copied.active,
       muted = muted ?? copied.muted,
       isOutDirection = isOutDirection ?? copied.isOutDirection,
       isInConference = isInConference ?? copied.isInConference,
       callState = callState ?? copied.callState,
       connectedAt = copied.connectedAt,
       durationSeconds = durationSeconds ?? copied.durationSeconds,
       qualityRating = qualityRating ?? copied.qualityRating,
       extraContext = extraContext ?? copied.extraContext;
}

class CallScreenState {
  final List<CallItemState> _calls;
  List<CallItemState> get calls => List.unmodifiable(_calls);
  List<CallItemState> get conferenceCalls =>
      _calls.where((call) => call.isInConference).toList();

  List<CallItemState> get controlTargets {
    final active =
        _calls
            .where(
              (call) =>
                  !call.isInConference && call.callState == CallState.connected,
            )
            .firstOrNull ??
        _calls
            .where(
              (call) =>
                  !call.isInConference &&
                  call.callState == CallState.newCall &&
                  call.isOutDirection,
            )
            .firstOrNull ??
        _calls
            .where(
              (call) =>
                  !call.isInConference &&
                  call.callState == CallState.connectionLost,
            )
            .firstOrNull ??
        _calls
            .where((call) => call.callState == CallState.connected)
            .firstOrNull ??
        _calls
            .where((call) => call.callState == CallState.newCall)
            .firstOrNull ??
        _calls
            .where((call) => call.callState == CallState.connectionLost)
            .firstOrNull ??
        _calls.firstOrNull;
    if (active == null) return [];
    return active.isInConference
        ? [
            active,
            ...conferenceCalls.where((call) => call.callId != active.callId),
          ]
        : [active];
  }

  final bool isSwitching;
  final String switchError;
  final List<AudioRouteData>? audioRoutes;
  final CallScreenView callScreenView;
  final String? transferCallId;
  final String enteredDtmfSequence;

  CallScreenState(
    this._calls, {
    required this.audioRoutes,
    required this.callScreenView,
    required this.enteredDtmfSequence,
    this.transferCallId,
    this.isSwitching = false,
    this.switchError = '',
  });

  CallScreenState.copy({
    required CallScreenState copied,
    List<AudioRouteData>? audioRoutes,
    CallScreenView? callScreenView,
    String? transferCallId,
    List<CallItemState>? calls,
    String? enteredDtmfSequence,
    bool? isSwitching,
    String? switchError,
  }) : isSwitching = isSwitching ?? copied.isSwitching,
       switchError = switchError ?? copied.switchError,
       audioRoutes = audioRoutes ?? copied.audioRoutes,
       _calls = calls ?? copied.calls,
       callScreenView = callScreenView ?? copied.callScreenView,
       transferCallId =
           (callScreenView ?? copied.callScreenView) == CallScreenView.transfer
           ? transferCallId ?? copied.transferCallId
           : null,
       enteredDtmfSequence = enteredDtmfSequence ?? copied.enteredDtmfSequence {
    log(
      "CallScreenState.copy: preffered call view state = $callScreenView, copied = ${copied.callScreenView} ",
    );
  }
}

enum CallScreenView { call, dtmf, transfer }
