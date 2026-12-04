part of 'call.dart';

String formatDuration(int seconds) {
  Duration duration = Duration(seconds: seconds);
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  String minutes = twoDigits(duration.inMinutes.remainder(60));
  String secs = twoDigits(duration.inSeconds.remainder(60));
  return "$minutes:$secs";
}

Color colorForQualityRating(double qualityRating) {
  if (qualityRating > 4.2) {
    return Colors.green;
  } else if (qualityRating > 2.5) {
    return Colors.yellow;
  } else if (qualityRating > 0.0) {
    return Colors.red;
  } else {
    return const Color.fromARGB(255, 125, 0, 0);
  }
}

class CallItem extends StatelessWidget {
  final int index;
  final bool lifted;

  const CallItem(this.index, {this.lifted = false, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 75),
        child: BlocBuilder<CallBloc, CallScreenState>(
          builder: (context, state) {
            final separate = state.conferenceCalls.isNotEmpty;
            return Padding(
              padding: separate
                  ? const EdgeInsets.fromLTRB(8, 20, 8, 0)
                  : EdgeInsets.zero,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      separate &&
                          state.controlTargets.firstOrNull?.callId !=
                              state.calls[index].callId
                      ? const Color(0xfffafafc)
                      : ColorsMts.mtsBgGrey,
                  boxShadow: lifted
                      ? const [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ]
                      : null,
                  borderRadius: BorderRadius.all(
                    Radius.circular(separate ? 16.0 : 10.0),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: separate ? 100 : 75),
                  child: Row(
                    children: [
                      if (!separate)
                        _getStateIcon(state.calls[index].callState),
                      Expanded(
                        flex: 2, // 20%
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _getCallNumberRow(index),
                            if (state.calls[index].extraContext.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Text(
                                  state.calls[index].extraContext,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'mtscompact',
                                    fontSize: 12,
                                    color: ColorsMts.mtsTextGrey,
                                  ),
                                ),
                              ),
                            _geControlButtonsRow(index),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

StatelessWidget _getStateIcon(CallState callState) {
  return Icon(
    switch (callState) {
      CallState.connected => CupertinoIcons.play_fill,
      CallState.connectionLost => CupertinoIcons.wifi_slash,
      _ => CupertinoIcons.pause_fill,
    },
    color: ColorsMts.grey,
    size: 50,
  );
}

Widget _getCallNumberRow(int index) {
  return Padding(
    padding: const EdgeInsets.only(top: 10, left: 10, right: 10, bottom: 0),
    child: BlocBuilder<CallBloc, CallScreenState>(
      builder: (context, state) {
        final separate = state.conferenceCalls.isNotEmpty;
        final call = state.calls[index];
        final status = switch (call.callState) {
          CallState.connected => 'Connected',
          CallState.onHold => 'OnHold',
          CallState.connectionLost => 'No connect',
          CallState.newCall => 'New',
          _ => call.callState.name,
        };
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                separate
                    ? '${call.displayPresentation}:  $status'
                    : call.displayPresentation,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontFamily: separate ? 'mtscompact' : 'mtswide',
                  fontWeight: FontWeight.w400,
                  fontSize: separate ? 17 : 12,
                  color: Colors.black,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            if (state.calls[index].callState == CallState.connected &&
                state.calls[index].qualityRating > 0)
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colorForQualityRating(
                    state.calls[index].qualityRating,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

Widget _geControlButtonsRow(int index) {
  return Padding(
    padding: const EdgeInsets.only(top: 10, left: 10, right: 10, bottom: 0),
    child: BlocBuilder<CallBloc, CallScreenState>(
      builder: (context, state) {
        final call = state.calls[index];
        final durationSeconds = call.displayDurationSeconds;
        final participantCount = state.conferenceCalls.length;
        final canJoin =
            call.isEstablished &&
            !call.isInConference &&
            participantCount > 0 &&
            participantCount < TelecomManager.maxConferenceSize;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (durationSeconds != null)
              Text(
                formatDuration(durationSeconds),
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontFamily: state.conferenceCalls.isNotEmpty
                      ? 'mtscompact'
                      : 'mtswide',
                  fontWeight: FontWeight.w400,
                  fontSize: state.conferenceCalls.isNotEmpty ? 17 : 12,
                  color: ColorsMts.mtsTextGrey,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (canJoin)
                  _ConferenceCallButton(
                    tooltip: 'Add to conference',
                    icon: const Icon(
                      Icons.add_call,
                      color: ColorsMts.black,
                      size: 20,
                    ),
                    onPressed: state.isSwitching
                        ? null
                        : () => _runConferenceAction(
                            context,
                            (telecom) =>
                                telecom.addToConference(callId: call.callId),
                          ),
                  ),
                _getTerminateButton(index, compact: canJoin),
                switch (state.calls[index].callState) {
                  CallState.newCall =>
                    (state.calls[index].isOutDirection
                        ? const SizedBox()
                        : _getAcceptButton(index)),
                  CallState.connectionLost => const SizedBox(),
                  _ => _getHoldResumeButton(
                    index,
                    state,
                    context,
                    compact: canJoin,
                  ),
                },
              ],
            ),
          ],
        );
      },
    ),
  );
}

Widget _getTerminateButton(int index, {required bool compact}) {
  return BlocBuilder<CallBloc, CallScreenState>(
    builder: (context, state) {
      void terminate() {
        final event = TerminateScreenEvent(callId: state.calls[index].callId);
        context.read<CallBloc>().add(event);
      }

      if (compact) {
        return _ConferenceCallButton(
          tooltip: 'Terminate',
          icon: const Icon(
            Icons.call_end_outlined,
            color: ColorsMts.mtsRed,
            size: 20,
          ),
          onPressed: state.isSwitching ? null : terminate,
        );
      }
      return TextButton(
        onPressed: state.isSwitching ? null : terminate,
        style: ButtonStyle(
          backgroundColor: MaterialStateProperty.all(Colors.transparent),
          side: MaterialStateProperty.all(BorderSide.none),
          overlayColor: MaterialStateProperty.all(ColorsMts.mtsBgGrey),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.phone_down_fill,
              color: ColorsMts.mtsRed,
              size: 20,
            ),
            SizedBox(width: 5),
            Text(
              'Terminate',
              style: TextStyle(
                fontFamily: 'mtswide',
                fontWeight: FontWeight.w400,
                fontSize: 12,
                color: Colors.black,
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _getHoldResumeButton(
  index,
  CallScreenState state,
  BuildContext context, {
  required bool compact,
}) {
  final call = state.calls[index];
  void holdOrResume() {
    if (state.isSwitching) return;
    if (call.active != true && state.conferenceCalls.isNotEmpty) {
      context.read<CallBloc>().add(
        SwitchConferenceLineEvent(callId: call.callId),
      );
    } else {
      context.read<CallBloc>().add(
        call.active == true
            ? HoldScreenEvent(callId: call.callId)
            : ResumeScreenEvent(callId: call.callId),
      );
    }
  }

  if (compact &&
      call.active != null &&
      !(call.active != true && state.conferenceCalls.isNotEmpty)) {
    return _ConferenceCallButton(
      tooltip: call.active == true ? 'Hold' : 'Resume',
      icon: Icon(
        call.active == true
            ? CupertinoIcons.pause_fill
            : CupertinoIcons.phone_fill,
        color: ColorsMts.mtsButtonAcceptGreen,
        size: 20,
      ),
      onPressed: state.isSwitching ? null : holdOrResume,
    );
  }
  return state.calls[index].active != null
      ? TextButton(
          onPressed: state.isSwitching ? null : holdOrResume,
          style: ButtonStyle(
            backgroundColor: MaterialStateProperty.all(Colors.transparent),
            side: MaterialStateProperty.all(BorderSide.none),
            overlayColor: MaterialStateProperty.all(ColorsMts.mtsBgGrey),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              BlocBuilder<CallBloc, CallScreenState>(
                builder: (context, state) {
                  return Icon(
                    state.calls[index].active == true
                        ? CupertinoIcons.pause_fill
                        : state.conferenceCalls.isNotEmpty
                        ? Icons.play_arrow_outlined
                        : CupertinoIcons.phone_fill,
                    color: ColorsMts.mtsButtonAcceptGreen,
                    size: 20,
                  );
                },
              ),
              const SizedBox(width: 5),
              BlocBuilder<CallBloc, CallScreenState>(
                builder: (context, state) {
                  return Text(
                    state.calls[index].active == true
                        ? 'Hold'
                        : state.conferenceCalls.isNotEmpty
                        ? 'Switch'
                        : 'Resume',
                    style: TextStyle(
                      fontFamily: state.conferenceCalls.isNotEmpty
                          ? 'mtscompact'
                          : 'mtswide',
                      fontWeight: FontWeight.w400,
                      fontSize: state.conferenceCalls.isNotEmpty ? 14 : 12,
                      color: state.conferenceCalls.isNotEmpty
                          ? ColorsMts.mtsTextGrey
                          : Colors.black,
                    ),
                  );
                },
              ),
            ],
          ),
        )
      : const SizedBox();
}

Widget _getAcceptButton(index) {
  return BlocBuilder<CallBloc, CallScreenState>(
    builder: (context, state) {
      return TextButton(
        onPressed: () {
          final event = AcceptScreenEvent(callId: state.calls[index].callId);
          context.read<CallBloc>().add(event);
        },
        style: ButtonStyle(
          backgroundColor: MaterialStateProperty.all(Colors.transparent),
          side: MaterialStateProperty.all(BorderSide.none),
          overlayColor: MaterialStateProperty.all(ColorsMts.mtsBgGrey),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BlocBuilder<CallBloc, CallScreenState>(
              builder: (context, state) {
                return const Icon(
                  CupertinoIcons.phone_fill,
                  color: ColorsMts.mtsButtonAcceptGreen,
                  size: 20,
                );
              },
            ),
            const SizedBox(width: 5),
            BlocBuilder<CallBloc, CallScreenState>(
              builder: (context, state) {
                return const Text(
                  'Accept',
                  style: TextStyle(
                    fontFamily: 'mtswide',
                    fontWeight: FontWeight.w400,
                    fontSize: 12,
                    color: Colors.black,
                  ),
                );
              },
            ),
          ],
        ),
      );
    },
  );
}
