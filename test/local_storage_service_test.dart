import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LocalStorageService', () {
    late LocalStorageService storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await LocalStorageService.create();
    });

    test('returns default profile when nothing is saved and persists updates',
        () async {
      expect(storage.loadProfile(), UserProfile.defaults());

      const custom = UserProfile(
        driverName: 'João',
        vehicleInfo: 'Fiorino ABC-1234',
        workPeriodStart: '07:30',
        workPeriodEnd: '16:30',
        overtimeThresholdMinutes: 480,
        overtimeHourlyRate: 45.5,
        monthlyContractValue: 5200.0,
        deductStopsFromWorkedTime: false,
      );

      await storage.saveProfile(custom);
      expect(storage.loadProfile(), custom);
    });

    test('upserts, sorts newest-first, detects active shift and deletes',
        () async {
      final older = WorkShift(
        id: 'shift-old',
        startTime: DateTime(2026, 12, 1, 8, 0),
        endTime: DateTime(2026, 12, 1, 17, 0),
        startOdometerKm: 500,
        endOdometerKm: 620,
      );
      final active = WorkShift(
        id: 'shift-active',
        startTime: DateTime(2026, 12, 7, 8, 0),
        startOdometerKm: 620,
        stops: [
          RouteStop(
            id: 'stop-1',
            startTime: DateTime(2026, 12, 7, 11, 0),
            reason: 'Carga/Descarga',
          ),
        ],
      );

      await storage.upsertShift(older);
      await storage.upsertShift(active);

      final loaded = storage.loadShifts();
      expect(loaded.length, 2);
      expect(loaded.first.id, 'shift-active');
      expect(loaded.last.id, 'shift-old');
      expect(storage.getActiveShift()?.id, 'shift-active');
      expect(loaded.first.stops.first.reason, 'Carga/Descarga');

      await storage.deleteShift('shift-active');
      expect(storage.loadShifts().length, 1);
      expect(storage.getActiveShift(), isNull);
    });
  });
}
