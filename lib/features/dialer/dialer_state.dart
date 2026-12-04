part of 'dialer_bloc.dart';

enum CallSubmission { idle, pending, failed }

@immutable
class DialerState extends Equatable {
  final String enteredNumber;
  final CallSubmission callSubmission;

  const DialerState.initial({this.enteredNumber = ""})
    : callSubmission = CallSubmission.idle;

  const DialerState({
    required this.enteredNumber,
    this.callSubmission = CallSubmission.idle,
  });

  DialerState copyWith({
    String? enteredNumber,
    CallSubmission? callSubmission,
  }) {
    return DialerState(
      enteredNumber: enteredNumber ?? this.enteredNumber,
      callSubmission: callSubmission ?? this.callSubmission,
    );
  }

  @override
  List<Object?> get props => [enteredNumber, callSubmission];

  @override
  bool? get stringify => true;
}
