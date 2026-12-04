import 'dart:convert';
import 'dart:developer';
import 'package:flutter_voice_example/constants/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:exolve_voice_sdk/communicator/registration/registration_mode.dart';

import '../models/settings.dart';

class SettingsRepository {
  static saveSettings(Settings settings) async {
    final sharedPrefs = await SharedPreferences.getInstance();
    await sharedPrefs.setString(
      Keys.settingsPreferencesKey,
      jsonEncode(settings.toJson()),
    );
    log('SettingsRepository: saveSettings');
  }

  static Future<Settings> getSettings() async {
    final sharedPrefs = await SharedPreferences.getInstance();
    final savedString =
        sharedPrefs.getString(Keys.settingsPreferencesKey) ?? "";
    log(
      'SettingsRepository: getSettings hasSavedSettings=${savedString.isNotEmpty}',
    );
    return savedString.isNotEmpty
        ? Settings.fromJson(jsonDecode(savedString))
        : Settings(
            isRingtoneEnabled: false,
            isDetectLocationEnabled: true,
            registrationMode: RegistrationMode.whenActive,
          );
  }
}
