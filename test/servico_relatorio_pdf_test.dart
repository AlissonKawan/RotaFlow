import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/servico_relatorio_pdf.dart';
import 'package:rotaflow/services/shift_calculator.dart';

void main() {
  group('ServicoRelatorioPdf', () {
    test('gera nome padrao de arquivo mensal', () {
      expect(
        ServicoRelatorioPdf.nomeArquivoMensal(DateTime(2026, 12)),
        'Relatorio_RotaFlow_2026-12.pdf',
      );
      expect(
        ServicoRelatorioPdf.nomeArquivoMensal(DateTime(2026, 3)),
        'Relatorio_RotaFlow_2026-03.pdf',
      );
    });

    test('gera PDF valido com jornadas e paradas', () async {
      const perfil = UserProfile(
        driverName: 'João Teste',
        vehicleInfo: 'ABC-1234',
        carPlate: 'XYZ-9876',
        overtimeHourlyRate: 40.0,
        monthlyContractValue: 4000.0,
      );

      final jornada = WorkShift(
        id: 'shift-1',
        startTime: DateTime(2026, 12, 10, 8, 0),
        endTime: DateTime(2026, 12, 10, 19, 0),
        vehicleType: VehicleType.moto,
        vehiclePlate: 'ABC-1234',
        startOdometerKm: 1000,
        endOdometerKm: 1125,
        stops: [
          RouteStop(
            id: 'stop-1',
            startTime: DateTime(2026, 12, 10, 12, 0),
            endTime: DateTime(2026, 12, 10, 13, 0),
            reason: 'Almoço',
          ),
        ],
      );

      final relatorio = ShiftCalculator.calculatePeriod([jornada], perfil);
      final bytes = await ServicoRelatorioPdf.gerarBytesPdf(
        relatorio: relatorio,
        perfil: perfil,
        mesReferencia: DateTime(2026, 12),
        incluirDetalhesDiarios: true,
        geradoEm: DateTime(2026, 12, 21, 14, 30),
      );

      expect(bytes.length, greaterThan(500));
      // Cabecalho padrao de arquivos PDF: %PDF-
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });

    test('gera PDF valido mesmo sem jornadas no mes', () async {
      const perfil = UserProfile();
      final relatorio = ShiftCalculator.calculatePeriod(const [], perfil);

      final bytes = await ServicoRelatorioPdf.gerarBytesPdf(
        relatorio: relatorio,
        perfil: perfil,
        mesReferencia: DateTime(2026, 11),
        incluirDetalhesDiarios: false,
      );

      expect(bytes.length, greaterThan(300));
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });
}
