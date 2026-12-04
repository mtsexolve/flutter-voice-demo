import 'dart:async';
import 'package:exolve_voice_sdk/call/call_state.dart';
import 'package:exolve_voice_sdk/communicator/audioroute/audioroute.dart';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_voice_example/features/selector/selector_bloc.dart';
import 'package:flutter_voice_example/features/dialer/dialer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_voice_example/constants/colors_mts.dart';
import 'package:flutter_voice_example/constants/themes_mts.dart';
import 'package:flutter_voice_example/features/call/call_bloc.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter_svg/svg.dart';

import 'dtmf.dart';
import 'package:flutter_voice_example/core/telecom/telecom_manager.dart';
import 'package:flutter_voice_example/core/telecom/telecom_manager_interface.dart';

part 'call_item.dart';
part 'call_control_panel.dart';
part 'conference_item.dart';

class CallScreen extends StatelessWidget {
  const CallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CallBloc, CallScreenState>(
      builder: (context, state) {
        log("call_screen: state of call screen is ${state.callScreenView}");

        Widget view;
        switch (state.callScreenView) {
          case CallScreenView.call:
            view = Column(
              children: [
                Expanded(
                  flex: 10, // 20%
                  child: CallsList(state: state),
                ),
                const CallsControlPanel(),
              ],
            );
            break;
          case CallScreenView.dtmf:
            view = Dtmf(state: state);
            break;
          case CallScreenView.transfer:
            view = Dialer(key: ValueKey('transfer'));
            break;
          default:
            view = Text('');
            break;
        }

        return Padding(
          padding: EdgeInsets.only(
            left: state.conferenceCalls.isNotEmpty ? 0.0 : 5.0,
            right: state.conferenceCalls.isNotEmpty ? 0.0 : 5.0,
          ),
          child: view,
        );
      },
    );
  }
}

class CallsList extends StatefulWidget {
  final CallScreenState state;
  const CallsList({required this.state, super.key});

  @override
  State<CallsList> createState() => _CallsListState();
}

class _CallsListState extends State<CallsList> {
  CallScreenState get state => widget.state;
  final _scroll = ScrollController();
  Timer? _highlightTimer;
  String? _highlightedId;

  @override
  void didUpdateWidget(covariant CallsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.state.conferenceCalls
        .map((call) => call.callId)
        .toSet();
    final added = state.conferenceCalls
        .where((call) => !previous.contains(call.callId))
        .lastOrNull;
    if (added != null) {
      _highlightTimer?.cancel();
      _highlightedId = added.callId;
      _highlightTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _highlightedId = null);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          final index = state.conferenceCalls.indexWhere(
            (call) => call.callId == added.callId,
          );
          _scroll.animateTo(
            (index * 74.0 - 8)
                .clamp(0, _scroll.position.maxScrollExtent)
                .toDouble(),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _showCallPairActions(
    BuildContext context,
    String firstId,
    String secondId,
  ) async {
    if (ModalRoute.of(context)?.isCurrent == false) return;

    final bloc = context.read<CallBloc>();
    final telecom = bloc.telecomManager;
    bool canCombine() =>
        telecom.canCreateConference(callId: firstId, otherCallId: secondId);
    final calls = bloc.state.calls;
    final first = calls.where((call) => call.callId == firstId).firstOrNull;
    final second = calls.where((call) => call.callId == secondId).firstOrNull;
    if (first == null || second == null || !canCombine()) return;

    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<_CallPairAction>(
      context: context,
      barrierColor: const Color(0x33000000),
      builder: (dialogContext) => _CallPairDialog(
        firstName: first.displayPresentation,
        secondName: second.displayPresentation,
        onCombine: () =>
            Navigator.of(dialogContext).pop(_CallPairAction.combine),
        onTransfer:
            telecom.canTransferToCall(callId: firstId, targetCallId: secondId)
            ? () => Navigator.of(dialogContext).pop(_CallPairAction.transfer)
            : null,
      ),
    );
    final subscription = bloc.stream.listen((_) {
      if (route.isActive && !canCombine()) navigator.removeRoute(route);
    });
    _CallPairAction? action;
    try {
      action = await navigator.push(route);
    } finally {
      unawaited(subscription.cancel());
    }
    if (action == null || !context.mounted) return;

    if (action == _CallPairAction.combine) {
      await _runConferenceAction(
        context,
        (telecom) =>
            telecom.createConference(callId: firstId, otherCallId: secondId),
      );
      return;
    }

    try {
      await telecom.transferToCall(callId: firstId, targetCallId: secondId);
    } catch (error, stackTrace) {
      log(
        'Call transfer could not be started',
        error: error,
        stackTrace: stackTrace,
      );
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Could not transfer the calls.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final calls = state.calls;
    final conference = state.conferenceCalls;
    final regularCalls = calls.indexed
        .where((entry) => !entry.$2.isInConference)
        .toList();
    final telecom = context.read<CallBloc>().telecomManager;
    return Column(
      children: [
        if (conference.isNotEmpty) _ConferenceHeader(state: state),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 8),
            itemCount:
                conference.length +
                regularCalls.length +
                (conference.isNotEmpty && regularCalls.isNotEmpty ? 1 : 0),
            itemBuilder: (_, position) {
              if (position < conference.length) {
                final call = conference[position];
                return _ConferenceItem(
                  key: ValueKey(call.callId),
                  call: call,
                  highlighted: call.callId == _highlightedId,
                );
              }
              final hasSeparator =
                  conference.isNotEmpty && regularCalls.isNotEmpty;
              if (hasSeparator && position == conference.length) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Text(
                    'Separate calls · ${regularCalls.length}',
                    style: const TextStyle(
                      fontFamily: 'mtscompact',
                      fontSize: 15,
                      color: ColorsMts.mtsTextGrey,
                    ),
                  ),
                );
              }
              final (index, call) =
                  regularCalls[position -
                      conference.length -
                      (hasSeparator ? 1 : 0)];
              final canDrag = calls.any(
                (other) => telecom.canCreateConference(
                  callId: call.callId,
                  otherCallId: other.callId,
                ),
              );
              return DragTarget<String>(
                key: ValueKey(call.callId),
                onWillAcceptWithDetails: (details) =>
                    telecom.canCreateConference(
                      callId: details.data,
                      otherCallId: call.callId,
                    ),
                onAcceptWithDetails: (details) =>
                    _showCallPairActions(context, details.data, call.callId),
                builder: (context, candidates, _) => _DraggableCallItem(
                  callId: call.callId,
                  index: index,
                  enabled: canDrag,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DraggableCallItem extends StatefulWidget {
  final String callId;
  final int index;
  final bool enabled;

  const _DraggableCallItem({
    required this.callId,
    required this.index,
    required this.enabled,
  });

  @override
  State<_DraggableCallItem> createState() => _DraggableCallItemState();
}

class _DraggableCallItemState extends State<_DraggableCallItem> {
  static const _liftScale = 1.04;
  static const _animationDuration = Duration(milliseconds: 220);
  double _startY = 0;
  double? _returnOffset;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CallBloc>();
    final callId = widget.callId;
    final item = CallItem(widget.index);
    return LayoutBuilder(
      builder: (context, constraints) => LongPressDraggable<String>(
        data: callId,
        delay: const Duration(milliseconds: 400),
        axis: Axis.vertical,
        maxSimultaneousDrags: widget.enabled ? 1 : 0,
        hapticFeedbackOnStart: false,
        onDragStarted: () {
          final box = context.findRenderObject()! as RenderBox;
          _startY = box.localToGlobal(Offset.zero).dy;
          HapticFeedback.mediumImpact();
        },
        onDragEnd: (details) =>
            setState(() => _returnOffset = details.offset.dy - _startY),
        feedback: SizedBox(
          width: constraints.maxWidth,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: _liftScale),
            duration: _animationDuration,
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Material(
              type: MaterialType.transparency,
              child: BlocProvider.value(
                value: bloc,
                child: BlocBuilder<CallBloc, CallScreenState>(
                  builder: (context, state) {
                    final index = state.calls.indexWhere(
                      (call) => call.callId == callId,
                    );
                    return index < 0
                        ? const SizedBox.shrink()
                        : CallItem(index, lifted: true);
                  },
                ),
              ),
            ),
          ),
        ),
        childWhenDragging: IgnorePointer(
          child: Opacity(opacity: 0, child: item),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: _returnOffset == null ? 0 : 1, end: 0),
          duration: _animationDuration,
          curve: Curves.easeOutBack,
          builder: (context, progress, child) => Transform.translate(
            offset: Offset(0, (_returnOffset ?? 0) * progress),
            transformHitTests: false,
            child: Transform.scale(
              scale: 1 + (_liftScale - 1) * progress,
              transformHitTests: false,
              child: child,
            ),
          ),
          child: item,
        ),
      ),
    );
  }
}

enum _CallPairAction { combine, transfer }

class _CallPairDialog extends StatelessWidget {
  final String firstName;
  final String secondName;
  final VoidCallback onCombine;
  final VoidCallback? onTransfer;

  const _CallPairDialog({
    required this.firstName,
    required this.secondName,
    required this.onCombine,
    this.onTransfer,
  });

  @override
  Widget build(BuildContext context) {
    const person = Icon(Icons.person_outline, size: 17, color: ColorsMts.black);
    const nameStyle = TextStyle(
      fontFamily: 'mtscompact',
      fontWeight: FontWeight.w300,
      fontSize: 17,
      color: ColorsMts.black,
    );
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width >= 400 ? 24 : 0,
        vertical: 16,
      ),
      elevation: 0,
      backgroundColor: ColorsMts.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: ColorsMts.grey, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                person,
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    firstName,
                    style: nameStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    secondName,
                    style: nameStyle,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                person,
              ],
            ),
            const SizedBox(height: 24),
            _CallPairActionButton(
              title: 'Combine calls',
              hint: 'Create a conference',
              onTap: onCombine,
            ),
            if (onTransfer != null) ...[
              const SizedBox(height: 16),
              _CallPairActionButton(
                title: 'Transfer call',
                hint: 'Merge calls and leave conversation',
                onTap: onTransfer!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CallPairActionButton extends StatelessWidget {
  final String title;
  final String hint;
  final VoidCallback onTap;

  const _CallPairActionButton({
    required this.title,
    required this.hint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ColorsMts.mtsGrey,
      elevation: 12,
      shadowColor: const Color(0x40000000),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Column(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'mtscompact',
                  fontSize: 20,
                  color: ColorsMts.white,
                ),
              ),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: ColorsMts.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
