import 'dart:developer';
import 'package:exolve_voice_sdk/communicator/registration/registration_mode.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_voice_example/features/utils/request_permission.dart';
import 'package:meta/meta.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/store/dialer_repository.dart';
import '../../core/telecom/telecom_manager_interface.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';
import 'package:flutter_native_contact_picker/model/contact.dart';
import 'package:exolve_voice_sdk/communicator/configuration_manager.dart';

part 'dialer_event.dart';
part 'dialer_state.dart';

class DialerBloc extends Bloc<DialerEvent, DialerState> {
  final ConfigurationManager configurationManager = ConfigurationManager();

  final ITelecomManager telecomManager;
  bool _isTransferring = false;
  DialerBloc({required this.telecomManager})
    : super(const DialerState.initial()) {
    on<DialerButtonPressedEvent>((event, emit) {
      _addDigitToEnteredNumber(event.digit, emit);
    });
    on<RemoveDigitEvent>((event, emit) {
      _removeDigitFromEnteredNumber(emit);
    });
    on<RemoveAllDigitsEvent>((event, emit) {
      _removeAllDigitsFromEnteredNumber(emit);
    });
    on<CreateCallEvent>((event, emit) => _call(state.enteredNumber, emit));
    on<RestoreLastDialedNumberEvent>((event, emit) async {
      final number = await DialerRepository.getLastDialedNumber();
      if (number != null) {
        emit(state.copyWith(enteredNumber: number));
      }
    });
    on<ContactPickerClickedEvent>((event, emit) async {
      final number = await event.pickPhoneNumber();
      if (number != null) {
        emit(state.copyWith(enteredNumber: number));
      }
    });
  }

  void _addDigitToEnteredNumber(String digit, Emitter<DialerState> emit) {
    emit(state.copyWith(enteredNumber: state.enteredNumber + digit));
  }

  void _removeDigitFromEnteredNumber(Emitter<DialerState> emit) {
    if (state.enteredNumber.isEmpty) return;
    emit(
      state.copyWith(
        enteredNumber: state.enteredNumber.substring(
          0,
          state.enteredNumber.length - 1,
        ),
      ),
    );
  }

  void _removeAllDigitsFromEnteredNumber(Emitter<DialerState> emit) {
    emit(state.copyWith(enteredNumber: ''));
  }

  Future<void> _call(String number, Emitter<DialerState> emit) async {
    if (number.isEmpty || state.callSubmission == CallSubmission.pending) {
      return;
    }

    emit(state.copyWith(callSubmission: CallSubmission.pending));
    var submission = CallSubmission.idle;
    var commandAccepted = false;
    try {
      final settings = await telecomManager.getSettings();

      bool isCallWithAccount = false;
      var callAccount = "";
      var callPassword = "";

      if (settings.registrationMode == RegistrationMode.perCallCredentials) {
        final account = await telecomManager.getAccount();
        if (account == null) {
          return;
        }
        final login = account.login;
        final password = account.password;
        if (login != null && password != null) {
          isCallWithAccount = true;
          callAccount = login;
          callPassword = password;
        }
      }

      if (settings.isDetectLocationEnabled) {
        final status = await requestPermission(Permission.locationWhenInUse);
        if (status != PermissionStatus.granted) {
          return;
        }
      }

      try {
        await DialerRepository.saveLastDialedNumber(number);
      } catch (error) {
        log('DialerBloc: failed to save last dialed number', error: error);
      }

      final extraContext = settings.callContext;
      if (extraContext.isNotEmpty && isCallWithAccount) {
        await telecomManager.makeCallWithAccountAndExtraContext(
          number: number,
          extraContext: extraContext,
          user: callAccount,
          password: callPassword,
        );
      } else if (extraContext.isNotEmpty) {
        await telecomManager.makeCallWithExtraContext(
          number: number,
          extraContext: extraContext,
        );
      } else if (isCallWithAccount) {
        await telecomManager.makeCallWithAccount(
          number: number,
          user: callAccount,
          password: callPassword,
        );
      } else {
        await telecomManager.makeCall(number: number);
      }
      commandAccepted = true;
      log('DialerBloc: outgoing call command completed');
    } catch (error, stackTrace) {
      submission = CallSubmission.failed;
      log(
        'DialerBloc: outgoing call command failed',
        error: error is PlatformException ? error.code : error.runtimeType,
        stackTrace: stackTrace,
      );
    } finally {
      if (!emit.isDone) {
        emit(
          state.copyWith(
            enteredNumber: commandAccepted && state.enteredNumber == number
                ? ''
                : state.enteredNumber,
            callSubmission: submission,
          ),
        );
      }
    }
  }

  Future<void> transfer(String callId) async {
    final number = state.enteredNumber;
    if (callId.isEmpty || number.isEmpty || _isTransferring) {
      return;
    }

    _isTransferring = true;
    try {
      await telecomManager.transfer(callId: callId, targetNumber: number);
      log('dialerBloc: transfer($number), callId=$callId');
    } finally {
      _isTransferring = false;
    }
  }
}
