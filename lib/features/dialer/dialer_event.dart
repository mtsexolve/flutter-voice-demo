part of 'dialer_bloc.dart';

abstract class DialerEvent {}

class DialerButtonPressedEvent extends DialerEvent {
  final String digit;
  DialerButtonPressedEvent({required this.digit});
}

class ContactPickerClickedEvent extends DialerEvent {
  ContactPickerClickedEvent();

  Future<String?> pickPhoneNumber() async {
    log("dialer_event: ContactPickerClickedEvent:");
    final status = await Permission.contacts.request();
    if (status.isGranted) {
      log(
        "dialer_event: ContactPickerClickedEvent: contact permissions is granted",
      );
      Contact? contact = await FlutterNativeContactPicker().selectContact();
      return contact?.phoneNumbers?.first.replaceAll(RegExp(r'[^0-9]'), '') ??
          "";
    }
    return null;
  }
}

class CreateCallEvent extends DialerEvent {}

class RestoreLastDialedNumberEvent extends DialerEvent {}

class RemoveDigitEvent extends DialerEvent {}

class RemoveAllDigitsEvent extends DialerEvent {}
