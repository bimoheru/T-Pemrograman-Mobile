import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProvider extends ChangeNotifier {
  SharedPreferences? _prefs;
  String _username = '';
  bool _isLoaded = false;

  String get username => _username;
  bool get hasUsername => _username.isNotEmpty;
  bool get isLoaded => _isLoaded;

  static const _usernameKey = 'username_key';

  UserProvider({SharedPreferences? prefs}) : _prefs = prefs {
    if (prefs != null) {
      _username = prefs.getString(_usernameKey) ?? '';
      _isLoaded = true;
    } else {
      _loadUsername();
    }
  }

  Future<void> _loadUsername() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    _username = prefs.getString(_usernameKey) ?? '';
    _isLoaded = true;
    notifyListeners();
  }

  Future<bool> saveUsername(String name) async {
    final trimmedName = name.trim();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    final saved = await prefs.setString(_usernameKey, trimmedName);
    if (saved) {
      _username = trimmedName;
      _isLoaded = true;
      notifyListeners();
    }
    return saved;
  }

  Future<bool> clearUsername() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    final removed = await prefs.remove(_usernameKey);
    if (removed) {
      _username = '';
      notifyListeners();
    }
    return removed;
  }
}
