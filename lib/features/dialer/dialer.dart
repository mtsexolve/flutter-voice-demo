import 'dart:developer';

import 'package:exolve_voice_sdk/communicator/registration/registration_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_voice_example/core/models/settings.dart';
import 'package:flutter_voice_example/features/account/account_bloc.dart';
import 'package:flutter_voice_example/features/call/call_bloc.dart';
import 'package:flutter_voice_example/features/dialer/dialer_bloc.dart';
import 'package:flutter_voice_example/features/dialer/dialer_bloc_manager.dart';
import 'package:flutter_voice_example/features/settings/settings_bloc.dart';
import 'package:flutter_voice_example/constants/colors_mts.dart';
import 'package:flutter_voice_example/constants/themes_mts.dart';
import 'package:flutter/cupertino.dart';

import '../../core/common_ui/dial_keyboard.dart';

class Dialer extends StatelessWidget {
  const Dialer({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.read<DialerBlocManager>();
    final id = (key as ValueKey?)?.value?.toString() ?? 'call';
    final bloc = manager.get(id);
    final bool isTransferDialer = (id == 'transfer');

    return BlocProvider.value(
      value: bloc,
      child: BlocConsumer<DialerBloc, DialerState>(
        listenWhen: (previous, current) =>
            !isTransferDialer &&
            previous.callSubmission != current.callSubmission &&
            current.callSubmission == CallSubmission.failed,
        listener: (context, state) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(
              content: Text('Could not place the call. Please try again.'),
            ),
          );
        },
        builder: (context, state) {
          return Padding(
            padding: const EdgeInsets.only(
              bottom: 16,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  state.enteredNumber,
                  style: const TextStyle(
                    fontFamily: 'mtswide',
                    fontWeight: FontWeight.w500,
                    fontSize: 32,
                    color: Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    left: 24,
                    right: 24,
                    top: 16,
                    bottom: 8,
                  ),
                  child: DialKeyboard(
                    dialButtonPressed: (String digit) {
                      context.read<DialerBloc>().add(
                        DialerButtonPressedEvent(digit: digit),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 52,
                      width: 52,
                      child: GestureDetector(
                        child: IconButton(
                          onPressed: () {
                            context.read<DialerBloc>().add(
                              ContactPickerClickedEvent(),
                            );
                          },
                          icon: SvgPicture.asset(
                            'assets/images/ic_btn_contacts.svg',
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      height: 92,
                      width: 92,
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      child: GestureDetector(
                        onLongPress: isTransferDialer
                            ? null
                            : () {
                                context.read<DialerBloc>().add(
                                  RestoreLastDialedNumberEvent(),
                                );
                              },
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          onPressed: isTransferDialer
                              ? () => _transfer(context)
                              : state.callSubmission == CallSubmission.pending
                              ? null
                              : () => bloc.add(CreateCallEvent()),
                          icon: (isTransferDialer)
                              ? Container(
                                  padding: EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Color(0xFF26CD58),
                                    shape: BoxShape.circle,
                                  ),
                                  child: SvgPicture.asset(
                                    'assets/images/ic_dialer_transfer.svg',
                                    width: 32,
                                    height: 32,
                                  ),
                                )
                              : SvgPicture.asset(
                                  'assets/images/ic_btn_call.svg',
                                  fit: BoxFit.fill,
                                ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 52,
                      width: 52,
                      child: GestureDetector(
                        onLongPress: () {
                          context.read<DialerBloc>().add(
                            RemoveAllDigitsEvent(),
                          );
                        },
                        child: IconButton(
                          onPressed: () {
                            context.read<DialerBloc>().add(RemoveDigitEvent());
                          },
                          icon: SvgPicture.asset(
                            'assets/images/ic_btn_remove_digit.svg',
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (isTransferDialer)
                  Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: OutlinedButton(
                      onPressed: () {
                        context.read<CallBloc>().add(
                          CallScreenViewChangedEvent(
                            callScreenView: CallScreenView.call,
                          ),
                        );
                      },
                      style: ThemesMts.callKeyGrey,
                      child: Transform.rotate(
                        angle: -90 * 3.14 / 180,
                        child: const Icon(
                          CupertinoIcons.back,
                          color: Colors.black,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _transfer(BuildContext context) async {
    final callBloc = context.read<CallBloc>();
    final callId = callBloc.state.transferCallId;
    if (callId == null) return;

    try {
      await context.read<DialerBloc>().transfer(callId);
    } catch (error, stackTrace) {
      log('Dialer: transfer failed', error: error, stackTrace: stackTrace);
      if (!context.mounted || callBloc.state.transferCallId != callId) return;

      final message = error is StateError
          ? error.message
          : 'Could not transfer the call. Please try again.';
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
