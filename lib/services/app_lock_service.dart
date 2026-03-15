import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/session_model.dart';

class AppLockService {
  static final AppLockService _instance = AppLockService._internal();
  factory AppLockService() => _instance;
  AppLockService._internal();

  static const MethodChannel _channel = MethodChannel('focuslock/apps');

  // SharedPreferences keys (must match Kotlin constants)
  static const String _keySessionActive = 'session_active';
  static const String _keyWhitelist = 'whitelist_packages';
  static const String _keySessionEndTime = 'session_end_time';

  Future<bool> startSession(FocusSession session) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save to SharedPreferences for the Kotlin service to read
      await prefs.setBool(_keySessionActive, true);
      await prefs.setString(
          _keyWhitelist, jsonEncode(session.whitelistPackages));
      await prefs.setInt(
          _keySessionEndTime, session.plannedEndTime.millisecondsSinceEpoch);

      // Notify Kotlin side via MethodChannel
      final result = await _channel.invokeMethod('startLockService', {
        'sessionActive': true,
        'whitelistPackages': session.whitelistPackages,
        'sessionEndTime': session.plannedEndTime.millisecondsSinceEpoch,
      });

      return result == true;
    } catch (e) {
      // Log but don't crash - the service state is already written to prefs
      return false;
    }
  }

  Future<bool> stopSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keySessionActive, false);
      await prefs.remove(_keySessionEndTime);

      final result = await _channel.invokeMethod('stopLockService');
      return result == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isSessionActive() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final active = prefs.getBool(_keySessionActive) ?? false;
      if (!active) return false;

      // Check if session has expired
      final endTime = prefs.getInt(_keySessionEndTime) ?? 0;
      if (endTime > 0 && DateTime.now().millisecondsSinceEpoch > endTime) {
        await stopSession();
        return false;
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isAccessibilityEnabled() async {
    try {
      final result = await _channel.invokeMethod('isAccessibilityEnabled');
      return result == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> openAccessibilitySettings() async {
    try {
      final result = await _channel.invokeMethod('openAccessibilitySettings');
      return result == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> hasUsageStatsPermission() async {
    try {
      final result = await _channel.invokeMethod('hasUsageStatsPermission');
      return result == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> openUsageStatsSettings() async {
    try {
      final result = await _channel.invokeMethod('openUsageStatsSettings');
      return result == true;
    } catch (e) {
      return false;
    }
  }

  Future<List<AppInfo>> getInstalledApps() async {
    try {
      final result =
          await _channel.invokeMethod('getInstalledApps') as List<dynamic>;
      return result
          .map((e) => AppInfo.fromMap(e as Map<dynamic, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }
}
