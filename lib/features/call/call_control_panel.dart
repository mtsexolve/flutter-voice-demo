part of 'call.dart';

class CallsControlPanel extends StatelessWidget {
  const CallsControlPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CallBloc, CallScreenState>(
      builder: (context, state) {
        log('call_keyboard: state.calls = ${state.calls}');
        final targets = state.controlTargets;
        final selected = targets.firstOrNull;
        final muted = targets.isNotEmpty && targets.every((call) => call.muted);
        final targetId = selected?.callId ?? '';
        return SizedBox(
          width: 272,
          height: 280,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CallKey(
                    title: 'Mute',
                    event: MuteScreenEvent(callId: targetId, state: state),
                    onPressed: () =>
                        _runConferenceAction(context, (telecom) async {
                          for (final call in targets) {
                            if (muted) {
                              await telecom.unmute(callId: call.callId);
                            } else {
                              await telecom.mute(callId: call.callId);
                            }
                          }
                        }),
                    style: ThemesMts.callKeyGrey.copyWith(
                      backgroundColor: WidgetStatePropertyAll(
                        muted ? const Color(0xffa3aac7) : ColorsMts.mtsBgGrey,
                      ),
                    ),
                    icon: const Icon(
                      Icons.mic_off_outlined,
                      color: ColorsMts.black,
                      size: 32,
                    ),
                    state: state,
                    context: context,
                  ),
                  CallKey(
                    title: 'Dtmf',
                    event: CallScreenViewChangedEvent(
                      callScreenView:
                          state.callScreenView == CallScreenView.dtmf
                          ? CallScreenView.call
                          : CallScreenView.dtmf,
                    ),
                    style: ThemesMts.callKeyGrey.copyWith(
                      backgroundColor: WidgetStatePropertyAll(
                        state.callScreenView == CallScreenView.dtmf
                            ? const Color(0xffa3aac7)
                            : ColorsMts.mtsBgGrey,
                      ),
                    ),
                    icon: const Icon(
                      Icons.dialpad,
                      color: ColorsMts.black,
                      size: 30,
                    ),
                    state: state,
                    context: context,
                  ),
                  CallKeyAudioRoute(state: state, context: context),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CallKeyDialer(
                    title: 'New call',
                    style: ThemesMts.callKeyGrey,
                    icon: const Icon(
                      Icons.add_call,
                      color: ColorsMts.black,
                      size: 32,
                    ),
                  ),
                  CallKey(
                    title: 'End call',
                    event: TerminateScreenEvent(callId: targetId),
                    onPressed: () =>
                        _runConferenceAction(context, (telecom) async {
                          for (final call in targets) {
                            await telecom.terminate(callId: call.callId);
                          }
                        }),
                    style: ThemesMts.callKeyRed,
                    icon: const Icon(
                      Icons.call_end_outlined,
                      color: ColorsMts.white,
                      size: 36,
                    ),
                    state: state,
                    context: context,
                  ),
                  CallKey(
                    title: 'Transfer',
                    enabled: selected?.callState == CallState.connected,
                    event: CallScreenViewChangedEvent.transfer(
                      callId: targetId,
                    ),
                    style: ThemesMts.callKeyGrey,
                    icon: const Icon(
                      Icons.phone_forwarded_outlined,
                      color: ColorsMts.black,
                      size: 32,
                    ),
                    state: state,
                    context: context,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class CallKey extends StatelessWidget {
  final String title;
  final Event event;
  final Icon icon;
  final ButtonStyle style;
  final CallScreenState state;
  final BuildContext context;
  final bool enabled;
  final VoidCallback? onPressed;

  const CallKey({
    required this.title,
    required this.event,
    required this.icon,
    required this.style,
    required this.state,
    required this.context,
    this.enabled = true,
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    log(
      'call_keyboard: callKey: state.calls = ${state.calls}, active = ${state.controlTargets.firstOrNull?.callId}',
    );
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      height: 101,
      width: 74,
      child: Column(
        children: [
          OutlinedButton(
            onPressed: enabled
                ? onPressed ?? () => context.read<CallBloc>().add(event)
                : null,
            style: style.copyWith(
              fixedSize: const WidgetStatePropertyAll(Size.square(74)),
              padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            child: icon,
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: ColorsMts.black,
              fontFamily: 'mtscompact',
              fontWeight: FontWeight.w400,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class CallKeyDialer extends StatelessWidget {
  final String title;
  final Icon icon;
  final ButtonStyle style;

  const CallKeyDialer({
    required this.title,
    required this.icon,
    required this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      height: 101,
      width: 74,
      child: Column(
        children: [
          OutlinedButton(
            onPressed: () {
              const select = SetSelectorOverride(
                selectorOverride: SelectorOverride.dialer,
              );
              context.read<SelectorBloc>().add(select);
            },
            style: style.copyWith(
              fixedSize: const WidgetStatePropertyAll(Size.square(74)),
              padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            child: icon,
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: ColorsMts.black,
              fontFamily: 'mtscompact',
              fontWeight: FontWeight.w400,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class CallKeyAudioRoute extends StatelessWidget {
  final CallScreenState state;
  final BuildContext context;

  const CallKeyAudioRoute({
    super.key,
    required this.state,
    required this.context,
  });

  String audioRouteIconPath(AudioRoute audioRoute) {
    switch (audioRoute) {
      case AudioRoute.earpiece:
        return 'assets/images/ic_route_earpiece.svg';
      case AudioRoute.speaker:
        return 'assets/images/ic_route_speaker.svg';
      case AudioRoute.headset:
        return 'assets/images/ic_route_headset.svg';
      case AudioRoute.headphones:
        return 'assets/images/ic_route_headphones.svg';
      case AudioRoute.bluetooth:
        return 'assets/images/ic_route_bluetooth.svg';
      case AudioRoute.unknown:
        return 'assets/images/ic_route_earpiece.svg';
    }
  }

  @override
  Widget build(BuildContext context) {
    AudioRouteData? activeAudioRouteData;
    int activeAudioRouteIndex = 0;
    int audioRoutesSize = 0;
    if (state.audioRoutes != null) {
      audioRoutesSize = state.audioRoutes!.length;
      final index = state.audioRoutes!.indexWhere(
        (audioRoute) => audioRoute.isActive == true,
      );
      if (index >= 0) {
        activeAudioRouteData = state.audioRoutes![index];
        activeAudioRouteIndex = index;
      }
    }

    return Theme(
      data: ThemeData(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: DropdownButton2<String>(
        value: activeAudioRouteData?.name ?? "",
        customButton: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          height: 101,
          width: 74,
          child: Column(
            children: [
              OutlinedButton(
                onPressed: (audioRoutesSize > 2)
                    ? null
                    : () {
                        final newIndex = (activeAudioRouteIndex == 1) ? 0 : 1;
                        context.read<CallBloc>().add(
                          AudioRouteChangedScreenEvent(
                            state: state,
                            name: state.audioRoutes![newIndex].name,
                          ),
                        );
                      },
                onLongPress: null,
                style: ThemesMts.callKeyGrey.copyWith(
                  fixedSize: const WidgetStatePropertyAll(Size.square(74)),
                  padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                ),
                child: SvgPicture.asset(
                  audioRouteIconPath(
                    activeAudioRouteData?.route ?? AudioRoute.unknown,
                  ),
                  width: 32,
                  height: 32,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                activeAudioRouteData?.name ?? "",
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: const TextStyle(
                  color: ColorsMts.black,
                  fontFamily: 'mtscompact',
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        underline: Container(),
        items: (state.audioRoutes ?? []).map((AudioRouteData item) {
          return DropdownMenuItem<String>(
            value: item.name,
            child: Text(
              item.name,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          );
        }).toList(),
        onChanged: (String? newValue) {
          if (newValue != null) {
            context.read<CallBloc>().add(
              AudioRouteChangedScreenEvent(state: state, name: newValue),
            );
          }
        },
      ),
    );
  }
}
