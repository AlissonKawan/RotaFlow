import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rotaflow/models/shift_summary.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/services/report_formatter.dart';
import 'package:rotaflow/utils/formatters.dart';

/// Responsavel por gerar o relatorio mensal do RotaFlow em formato PDF.
class ServicoRelatorioPdf {
  const ServicoRelatorioPdf._();

  /// Retorna o nome padrao do arquivo PDF para o mes informado.
  static String nomeArquivoMensal(DateTime mesReferencia) {
    final ano = mesReferencia.year.toString();
    final mes = mesReferencia.month.toString().padLeft(2, '0');
    return 'Relatorio_RotaFlow_$ano-$mes.pdf';
  }

  /// Gera os bytes do documento PDF com base no resumo ja calculado do periodo.
  static Future<Uint8List> gerarBytesPdf({
    required PeriodReportSummary relatorio,
    required UserProfile perfil,
    required DateTime mesReferencia,
    bool incluirDetalhesDiarios = true,
    DateTime? geradoEm,
  }) async {
    final doc = pw.Document(
      title:
          'Relatório RotaFlow - ${ReportFormatter.monthLabel(mesReferencia)}',
      author: perfil.driverName.trim().isNotEmpty
          ? perfil.driverName.trim()
          : 'RotaFlow',
    );

    final dataGeracao = geradoEm ?? DateTime.now();
    final indicesOrdenados = List.generate(relatorio.shifts.length, (i) => i)
      ..sort(
        (a, b) => relatorio.shifts[a].startTime.compareTo(
          relatorio.shifts[b].startTime,
        ),
      );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'RotaFlow  |  Gerado em ${AppFormatters.date(dataGeracao)} às ${AppFormatters.time(dataGeracao)}  |  Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
        ),
        build: (context) => [
          _construirCabecalho(
            relatorio: relatorio,
            perfil: perfil,
            mesReferencia: mesReferencia,
          ),
          pw.SizedBox(height: 14),
          _construirResumoFinanceiro(relatorio: relatorio, perfil: perfil),
          pw.SizedBox(height: 14),
          _construirTotaisPeriodo(relatorio: relatorio),
          if (incluirDetalhesDiarios && indicesOrdenados.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Detalhamento por dia',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey900,
              ),
            ),
            pw.SizedBox(height: 8),
            ...indicesOrdenados.map((i) {
              final shift = relatorio.shifts[i];
              final summary = relatorio.shiftSummaries[i];
              return _construirBlocoDia(shift: shift, summary: summary);
            }),
          ],
        ],
      ),
    );

    return doc.save();
  }

  /// Grava o PDF em arquivo temporario para compartilhamento no Android.
  static Future<File> salvarPdfTemporario({
    required Uint8List bytes,
    required DateTime mesReferencia,
  }) async {
    final diretorio = await getTemporaryDirectory();
    final caminho = p.join(diretorio.path, nomeArquivoMensal(mesReferencia));
    final arquivo = File(caminho);
    await arquivo.writeAsBytes(bytes, flush: true);
    return arquivo;
  }

  static pw.Widget _construirCabecalho({
    required PeriodReportSummary relatorio,
    required UserProfile perfil,
    required DateTime mesReferencia,
  }) {
    final linhasInfo = <String>[
      if (perfil.driverName.trim().isNotEmpty)
        'Motorista: ${perfil.driverName.trim()}',
      if (perfil.vehicleInfo.trim().isNotEmpty)
        'Moto: ${perfil.vehicleInfo.trim()}',
      if (perfil.carPlate.trim().isNotEmpty) 'Carro: ${perfil.carPlate.trim()}',
      'Dias selecionados: ${relatorio.totalDays}',
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.blue50,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.blue200),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'RELATÓRIO MENSAL - ${ReportFormatter.monthLabel(mesReferencia).toUpperCase()}',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 16,
            runSpacing: 4,
            children: linhasInfo
                .map(
                  (texto) => pw.Text(
                    texto,
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.blueGrey900,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  static pw.Widget _construirResumoFinanceiro({
    required PeriodReportSummary relatorio,
    required UserProfile perfil,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Fechamento financeiro',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey800,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Contrato mensal: ${AppFormatters.currency(relatorio.contractValue)}',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text(
                'Horas extras (${AppFormatters.currency(perfil.overtimeHourlyRate)}/h): ${AppFormatters.currency(relatorio.totalOvertimePay)}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'TOTAL A RECEBER',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey700,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                AppFormatters.currency(relatorio.grandTotalPay),
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _construirTotaisPeriodo({
    required PeriodReportSummary relatorio,
  }) {
    return pw.Row(
      children: [
        _cartaoMetrica(
          'KM percorridos',
          AppFormatters.km(relatorio.totalDistanceKm),
        ),
        pw.SizedBox(width: 8),
        _cartaoMetrica(
          'Horas trabalhadas',
          AppFormatters.duration(relatorio.totalWorkedDuration),
        ),
        pw.SizedBox(width: 8),
        _cartaoMetrica(
          'Paradas (${relatorio.totalStopsCount})',
          AppFormatters.duration(relatorio.totalStopsDuration),
        ),
        pw.SizedBox(width: 8),
        _cartaoMetrica(
          'Horas extras',
          AppFormatters.duration(relatorio.totalOvertimeDuration),
        ),
      ],
    );
  }

  static pw.Widget _cartaoMetrica(String titulo, String valor) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              titulo,
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              valor,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _construirBlocoDia({
    required dynamic shift,
    required ShiftSummary summary,
  }) {
    final endLabel = shift.endTime != null
        ? AppFormatters.time(shift.endTime!)
        : 'em andamento';
    final vehicleDesc = shift.resumoVeiculos as String;
    final kmPart = !(shift.usouMoto as bool)
        ? 'Sem KM (carro)'
        : ((shift.usouAmbosVeiculos as bool)
            ? '${AppFormatters.km(summary.distanceKm)} (moto)'
            : AppFormatters.km(summary.distanceKm));
    final extraPart = summary.overtimeDuration > Duration.zero
        ? '  |  Extra: ${AppFormatters.duration(summary.overtimeDuration)}'
        : '';

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${AppFormatters.date(shift.startTime)}  (${AppFormatters.time(shift.startTime)} - $endLabel)',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                vehicleDesc,
                style: const pw.TextStyle(
                  fontSize: 9.5,
                  color: PdfColors.grey800,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            '$kmPart  |  Trabalhado: ${AppFormatters.duration(summary.workedDuration)}$extraPart',
            style: const pw.TextStyle(
              fontSize: 9.5,
              color: PdfColors.blueGrey800,
            ),
          ),
          if (shift.stops.isNotEmpty) ...[
            pw.SizedBox(height: 5),
            ...shift.stops.map<pw.Widget>((stop) {
              final departureLabel = stop.endTime != null
                  ? 'Saída ${AppFormatters.time(stop.endTime!)}'
                  : 'no local';
              final switchLabel = stop.switchedToVehicleType != null
                  ? ' | Troca p/ ${stop.switchedToVehicleType!.label}'
                        '${(stop.switchedToVehiclePlate ?? '').isNotEmpty ? ' (${stop.switchedToVehiclePlate})' : ''}'
                  : '';
              return pw.Padding(
                padding: const pw.EdgeInsets.only(left: 10, top: 2),
                child: pw.Text(
                  '- ${stop.reason}: Chegada ${AppFormatters.time(stop.startTime)} | $departureLabel$switchLabel',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey800,
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
