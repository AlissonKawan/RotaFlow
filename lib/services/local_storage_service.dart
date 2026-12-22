import 'dart:convert';

import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  LocalStorageService(this._prefs);

  static const _profileKey = 'rotaflow_user_profile_v1';
  static const _shiftsKey = 'rotaflow_work_shifts_v1';
  static const _lastDriveSyncKey = 'rotaflow_ultimo_sync_drive_v1';
  static const _pendingDriveSyncKey = 'rotaflow_sync_pendente_v1';

  final SharedPreferences _prefs;

  static Future<LocalStorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalStorageService(prefs);
  }

  UserProfile loadProfile() {
    final raw = _prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) {
      return UserProfile.defaults();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(decoded);
    } catch (_) {
      return UserProfile.defaults();
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  List<WorkShift> loadShifts() {
    final raw = _prefs.getString(_shiftsKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final shifts = decoded
          .map((item) => WorkShift.fromJson(item as Map<String, dynamic>))
          .toList();
      shifts.sort((a, b) => b.startTime.compareTo(a.startTime));
      return shifts;
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveShifts(List<WorkShift> shifts) async {
    final sorted = List<WorkShift>.from(shifts)
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    final encoded = jsonEncode(sorted.map((s) => s.toJson()).toList());
    await _prefs.setString(_shiftsKey, encoded);
  }

  Future<List<WorkShift>> upsertShift(WorkShift shift) async {
    final shifts = List<WorkShift>.from(loadShifts());
    final index = shifts.indexWhere((item) => item.id == shift.id);
    if (index >= 0) {
      shifts[index] = shift;
    } else {
      shifts.add(shift);
    }
    await saveShifts(shifts);
    return loadShifts();
  }

  Future<List<WorkShift>> deleteShift(String shiftId) async {
    final shifts = List<WorkShift>.from(loadShifts())
      ..removeWhere((item) => item.id == shiftId);
    await saveShifts(shifts);
    return loadShifts();
  }

  WorkShift? getActiveShift() {
    for (final shift in loadShifts()) {
      if (shift.isOngoing) return shift;
    }
    return null;
  }

  DateTime? loadLastDriveSync() {
    final raw = _prefs.getString(_lastDriveSyncKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> saveLastDriveSync(DateTime dateTime) async {
    await _prefs.setString(_lastDriveSyncKey, dateTime.toIso8601String());
  }

  bool loadPendingDriveSync() {
    return _prefs.getBool(_pendingDriveSyncKey) ?? false;
  }

  Future<void> savePendingDriveSync(bool pending) async {
    await _prefs.setBool(_pendingDriveSyncKey, pending);
  }
}
