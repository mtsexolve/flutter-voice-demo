import 'dart:async';
import 'dart:developer';

import 'package:exolve_voice_sdk/communicator/call_client.dart';
import 'package:exolve_voice_sdk/communicator/contact_name_request.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

StreamSubscription<ContactNameRequest> subscribeContactNameRequests() {
  return CallClient().subscribeOnContactNameRequests().listen((request) async {
    String? name;
    try {
      name = await lookupContactName(request.phoneNumber);
    } catch (error) {
      log('ContactNameService: lookup failed: $error');
    }

    final extraContext = request.extraContext;
    await request.consumer.provide(
      name != null && extraContext != null && extraContext.isNotEmpty
          ? '$name with context: $extraContext'
          : name,
    );
  });
}

Future<String?> lookupContactName(String phoneNumber) async {
  final permission = await Permission.contacts.status;
  if (!permission.isGranted && !permission.isLimited) return null;

  final key = _significantDigits(phoneNumber);
  if (key.isEmpty) return null;

  final contacts = await FlutterContacts.getAll(
    properties: {ContactProperty.phone},
  );
  for (final contact in contacts) {
    final matches = contact.phones.any(
      (phone) => _significantDigits(phone.number) == key,
    );
    final displayName = contact.displayName?.trim();
    if (matches && displayName != null && displayName.isNotEmpty) {
      return displayName;
    }
  }
  return null;
}

String _significantDigits(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
}
