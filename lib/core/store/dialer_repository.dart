import 'package:flutter_voice_example/constants/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DialerRepository {
  static Future<String?> getLastDialedNumber() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(Keys.lastDialedNumberPreferencesKey);
  }

  static Future<void> saveLastDialedNumber(String number) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(Keys.lastDialedNumberPreferencesKey, number);
  }
}
