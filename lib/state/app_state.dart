import 'package:flutter/foundation.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';

class AppState extends ChangeNotifier {
  AppState(this._storage)
      : _profile = _storage.loadProfile(),
        _shifts = _storage.loadShifts();

  final LocalStorageService _storage;

  UserProfile _profile;
  List<WorkShift> _shifts;

  UserProfile get profile => _profile;
  List<WorkShift> get shifts => List.unmodifiable(_shifts);

  WorkShift? get activeShift {
    for (final shift in _shifts) {
      if (shift.isOngoing) return shift;
    }
    return null;
  }

  List<String> get recentCompanies {
    final seen = <String>{};
    final result = <String>[];
    for (final shift in _shifts) {
      for (final stop in shift.stops.reversed) {
        final name = stop.reason.trim();
        if (name.isEmpty) continue;
        final lower = name.toLowerCase();
        if (lower == 'almoço' || lower == 'pausa') continue;
        if (seen.add(lower)) {
          result.add(name);
          if (result.length >= 8) return result;
        }
      }
    }
    return result;
  }

  List<String> get recentPlates {
    final seen = <String>{};
    final result = <String>[];

    void addPlate(String raw) {
      final plate = raw.trim().toUpperCase();
      if (plate.isEmpty) return;
      if (seen.add(plate)) result.add(plate);
    }

    addPlate(_profile.vehicleInfo);
    addPlate(_profile.carPlate);
    for (final shift in _shifts) {
      addPlate(shift.vehiclePlate);
      for (final stop in shift.stops) {
        if (stop.switchedToVehiclePlate != null) {
          addPlate(stop.switchedToVehiclePlate!);
        }
      }
      if (result.length >= 6) break;
    }
    return result;
  }

  bool get isProfileConfigured =>
      _profile.monthlyContractValue > 0 ||
      _profile.overtimeHourlyRate > 0 ||
      _profile.driverName.trim().isNotEmpty ||
      _profile.vehicleInfo.trim().isNotEmpty ||
      _profile.carPlate.trim().isNotEmpty;

  Future<void> saveProfile(UserProfile updated) async {
    _profile = updated;
    await _storage.saveProfile(updated);
    notifyListeners();
  }

  Future<void> upsertShift(WorkShift shift) async {
    _shifts = await _storage.upsertShift(shift);
    notifyListeners();
  }

  Future<void> deleteShift(String shiftId) async {
    _shifts = await _storage.deleteShift(shiftId);
    notifyListeners();
  }
}
