import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/punishment_model.dart';

class SettingsProvider extends ChangeNotifier {
  List<String> _whitelistPackages = [];
  PunishmentType _defaultPunishmentType = PunishmentType.pushups;
  int _defaultPunishmentAmount = 50;
  double _emergencyMultiplier = 0.5;
  bool _cloudSyncEnabled = false;
  bool _isLoaded = false;

  // Punishment account for WeChat transfer
  String _punishmentWechatId = '';

  List<String> get whitelistPackages => _whitelistPackages;
  PunishmentType get defaultPunishmentType => _defaultPunishmentType;
  int get defaultPunishmentAmount => _defaultPunishmentAmount;
  double get emergencyMultiplier => _emergencyMultiplier;
  bool get cloudSyncEnabled => _cloudSyncEnabled;
  bool get isLoaded => _isLoaded;
  String get punishmentWechatId => _punishmentWechatId;

  int get emergencyAmount {
    return (_defaultPunishmentAmount * _emergencyMultiplier).round();
  }

  Future<void> loadSettings() async {
    if (_isLoaded) return;
    final prefs = await SharedPreferences.getInstance();

    final whitelistJson = prefs.getString('whitelist_packages') ?? '[]';
    try {
      _whitelistPackages =
          List<String>.from(jsonDecode(whitelistJson) as List);
    } catch (_) {
      _whitelistPackages = [];
    }

    final punishmentTypeIndex =
        prefs.getInt('default_punishment_type') ?? PunishmentType.pushups.index;
    _defaultPunishmentType = PunishmentType.values[punishmentTypeIndex];
    _defaultPunishmentAmount = prefs.getInt('default_punishment_amount') ?? 50;
    _emergencyMultiplier = prefs.getDouble('emergency_multiplier') ?? 0.5;
    _cloudSyncEnabled = prefs.getBool('cloud_sync_enabled') ?? false;
    _punishmentWechatId = prefs.getString('punishment_wechat_id') ?? '';

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> setWhitelistPackages(List<String> packages) async {
    _whitelistPackages = packages;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('whitelist_packages', jsonEncode(packages));
    notifyListeners();
  }

  Future<void> addToWhitelist(String packageName) async {
    if (!_whitelistPackages.contains(packageName)) {
      _whitelistPackages = [..._whitelistPackages, packageName];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'whitelist_packages', jsonEncode(_whitelistPackages));
      notifyListeners();
    }
  }

  Future<void> removeFromWhitelist(String packageName) async {
    _whitelistPackages =
        _whitelistPackages.where((p) => p != packageName).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'whitelist_packages', jsonEncode(_whitelistPackages));
    notifyListeners();
  }

  Future<void> setDefaultPunishmentType(PunishmentType type) async {
    _defaultPunishmentType = type;
    _defaultPunishmentAmount = type.defaultAmount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('default_punishment_type', type.index);
    await prefs.setInt('default_punishment_amount', _defaultPunishmentAmount);
    notifyListeners();
  }

  Future<void> setDefaultPunishmentAmount(int amount) async {
    _defaultPunishmentAmount = amount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('default_punishment_amount', amount);
    notifyListeners();
  }

  Future<void> setEmergencyMultiplier(double multiplier) async {
    _emergencyMultiplier = multiplier;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('emergency_multiplier', multiplier);
    notifyListeners();
  }

  Future<void> setCloudSyncEnabled(bool enabled) async {
    _cloudSyncEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('cloud_sync_enabled', enabled);
    notifyListeners();
  }

  Future<void> setPunishmentWechatId(String id) async {
    _punishmentWechatId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('punishment_wechat_id', id);
    notifyListeners();
  }
}
