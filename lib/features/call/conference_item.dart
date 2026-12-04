part of 'call.dart';

Future<void> _runConferenceAction(
  BuildContext context,
  Future<void> Function(ITelecomManager) action,
) async {
  try {
    await action(context.read<CallBloc>().telecomManager);
  } catch (error, stackTrace) {
    log(
      'Conference action could not be started',
      error: error,
      stackTrace: stackTrace,
    );
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Could not update the conference.')),
      );
    }
  }
}

class _ConferenceHeader extends StatelessWidget {
  final CallScreenState state;
  const _ConferenceHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final calls = state.conferenceCalls;
    final connectionIssue = calls.any(
      (call) => call.callState == CallState.connectionLost,
    );
    final active =
        state.controlTargets.firstOrNull?.isInConference == true &&
        calls.any((call) => call.callState == CallState.connected);
    final canReturn =
        calls.any((call) => call.isEstablished) &&
        !state.calls.any(
          (call) =>
              !call.isInConference &&
              ((call.callState == CallState.newCall && call.isOutDirection) ||
                  call.callState == CallState.connectionLost),
        );
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Conference · ${calls.length} ${calls.length == 1 ? "participant" : "participants"}',
              style: const TextStyle(
                fontFamily: 'mtscompact',
                fontWeight: FontWeight.w500,
                fontSize: 18,
                color: ColorsMts.callCardNumberLabel,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              state.isSwitching
                  ? 'Switching…'
                  : connectionIssue
                  ? 'Connection lost'
                  : active
                  ? 'Active'
                  : 'On hold',
              style: TextStyle(
                fontFamily: 'mtscompact',
                fontSize: 14,
                color: active && !state.isSwitching
                    ? ColorsMts.mtsButtonAcceptGreen
                    : ColorsMts.mtsTextGrey,
              ),
            ),
            if (!active ||
                state.isSwitching ||
                state.switchError.isNotEmpty) ...[
              const SizedBox(height: 8),
              Opacity(
                opacity: canReturn && !state.isSwitching ? 1 : .5,
                child: TextButton.icon(
                  onPressed: canReturn && !state.isSwitching
                      ? () => context.read<CallBloc>().add(
                          SwitchConferenceLineEvent(),
                        )
                      : null,
                  style: TextButton.styleFrom(
                    backgroundColor: ColorsMts.mtsBgGrey,
                    foregroundColor: ColorsMts.callCardNumberLabel,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_outlined, size: 22),
                  label: Text(
                    state.isSwitching ? 'Switching…' : 'Return to conference',
                    style: const TextStyle(
                      fontFamily: 'mtscompact',
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
            if (!active && !canReturn && !state.isSwitching) ...[
              const SizedBox(height: 8),
              Text(
                connectionIssue
                    ? 'Waiting for connection…'
                    : 'Wait for the separate call to connect or end before switching.',
                style: const TextStyle(
                  fontFamily: 'mtscompact',
                  fontSize: 13,
                  color: ColorsMts.mtsTextGrey,
                ),
              ),
            ],
            if (state.switchError.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                state.switchError,
                style: const TextStyle(
                  fontFamily: 'mtscompact',
                  fontSize: 13,
                  color: ColorsMts.mtsRed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConferenceItem extends StatelessWidget {
  final CallItemState call;

  final bool highlighted;
  const _ConferenceItem({
    super.key,
    required this.call,
    this.highlighted = false,
  });

  String get _state => switch (call.callState) {
    CallState.connected => 'Connected',
    CallState.onHold => 'On hold',
    CallState.connectionLost => 'Connection lost',
    _ => call.callState.name,
  };

  Future<void> _showActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: ColorsMts.white,
      barrierColor: const Color(0x4D000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                call.displayPresentation,
                maxLines: 2,
                style: const TextStyle(
                  fontFamily: 'mtscompact',
                  fontWeight: FontWeight.w500,
                  fontSize: 20,
                  color: ColorsMts.callCardNumberLabel,
                ),
              ),
              const SizedBox(height: 12),
              _ConferenceMenuAction(
                title: 'Separate call',
                subtitle: 'Keep this call outside the conference',
                icon: Icons.cancel_outlined,
                onTap: () => Navigator.pop(sheetContext, 'separate'),
              ),
              _ConferenceMenuAction(
                title: 'End call',
                subtitle: 'Disconnect this participant',
                icon: Icons.call_end_outlined,
                destructive: true,
                onTap: () => Navigator.pop(sheetContext, 'end'),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: ColorsMts.mtsBgGrey,
                  foregroundColor: ColorsMts.callCardNumberLabel,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontFamily: 'mtscompact',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    log('Conference participant menu: action=$action callId=${call.callId}');
    if (action == 'separate') {
      await _runConferenceAction(
        context,
        (telecom) => telecom.removeFromConference(callId: call.callId),
      );
    } else if (action == 'end') {
      context.read<CallBloc>().add(TerminateScreenEvent(callId: call.callId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      margin: const EdgeInsets.symmetric(horizontal: 8).copyWith(bottom: 6),
      padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
      decoration: BoxDecoration(
        color: ColorsMts.mtsBgGrey,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted
              ? ColorsMts.mtsButtonAcceptGreen
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.person_outline,
            size: 22,
            color: ColorsMts.mtsTextGrey,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  call.displayPresentation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'mtscompact',
                    fontSize: 17,
                    color: ColorsMts.callCardNumberLabel,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  highlighted ? 'Added to conference' : _state,
                  style: const TextStyle(
                    fontFamily: 'mtscompact',
                    fontSize: 13,
                    color: ColorsMts.mtsTextGrey,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              tooltip: 'Participant actions',
              onPressed: context.watch<CallBloc>().state.isSwitching
                  ? null
                  : () => _showActions(context),
              icon: const Text(
                '•••',
                style: TextStyle(
                  fontSize: 20,
                  color: ColorsMts.callCardNumberLabel,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConferenceMenuAction extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool destructive;
  final VoidCallback onTap;

  const _ConferenceMenuAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: destructive ? ColorsMts.mtsRed : ColorsMts.mtsTextGrey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'mtscompact',
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
                        color: destructive
                            ? ColorsMts.mtsRed
                            : ColorsMts.callCardNumberLabel,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'mtscompact',
                        fontSize: 13,
                        color: ColorsMts.mtsTextGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConferenceCallButton extends StatelessWidget {
  final String tooltip;
  final Icon icon;
  final VoidCallback? onPressed;

  const _ConferenceCallButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 38,
      child: IconButton(tooltip: tooltip, icon: icon, onPressed: onPressed),
    );
  }
}
