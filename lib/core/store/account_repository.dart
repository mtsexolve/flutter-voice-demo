import 'dart:convert';
import 'dart:developer';
import 'package:flutter_voice_example/constants/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/account.dart';

class AccountRepository {
  static saveAccount(Account account) async {
    final sharedPrefs = await SharedPreferences.getInstance();
    await sharedPrefs.setString(
      Keys.sharedPreferencesKey,
      jsonEncode(account.toJson()),
    );
    log('AccountRepository: saveAccount login = ${account.login}');
  }

  static Future<Account?> getAccount() async {
    final sharedPrefs = await SharedPreferences.getInstance();
    final savedString = sharedPrefs.getString(Keys.sharedPreferencesKey) ?? "";
    final account = savedString.isNotEmpty
        ? Account.fromJson(jsonDecode(savedString))
        : null;
    log('AccountRepository: getAccount login = ${account?.login}');
    return account;
  }
}
