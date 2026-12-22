import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rotaflow/models/shift_summary.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/report_formatter.dart';
import 'package:rotaflow/services/servico_google_drive.dart';
import 'package:rotaflow/services/servico_relatorio_pdf.dart';
import 'package:rotaflow/services/shift_calculator.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:rotaflow/utils/formatters.dart';
import 'package:share_plus/share_plus.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late DateTime _selectedMonth;
  final Set<String> _deselectedShiftIds = {};
  bool _includeDailyDetails = true;
  bool _gerandoPdf = false;
  bool _enviandoPdfDrive = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
  }

  List<WorkShift> _shiftsForMonth() {
    return widget.appState.shifts.where((shift) {
      return shift.startTime.year == _selectedMonth.year &&
          shift.startTime.month == _selectedMonth.month;
    }).toList();
  }

  Future<void> _copyReport(String message) async {
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Relatório copiado! Agora é só colar no WhatsApp.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _shareReport(String message) async {
    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject:
            'Relatório RotaFlow - ${ReportFormatter.monthLabel(_selectedMonth)}',
      ),
    );
  }

  Future<void> _compartilharPdf({
    required PeriodReportSummary report,
    required UserProfile profile,
  }) async {
    if (_gerandoPdf) return;
    setState(() => _gerandoPdf = true);

    try {
      final bytes = await ServicoRelatorioPdf.gerarBytesPdf(
        relatorio: report,
        perfil: profile,
        mesReferencia: _selectedMonth,
        incluirDetalhesDiarios: _includeDailyDetails,
      );
      final arquivo = await ServicoRelatorioPdf.salvarPdfTemporario(
        bytes: bytes,
        mesReferencia: _selectedMonth,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(arquivo.path)],
          subject:
              'Relatório PDF RotaFlow - ${ReportFormatter.monthLabel(_selectedMonth)}',
        ),
      );
    } catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível gerar o PDF: $erro'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _gerandoPdf = false);
      }
    }
  }

  Future<void> _salvarPdfNoDrive({
    required PeriodReportSummary report,
    required UserProfile profile,
  }) async {
    if (_enviandoPdfDrive) return;
    setState(() => _enviandoPdfDrive = true);

    try {
      final bytes = await ServicoRelatorioPdf.gerarBytesPdf(
        relatorio: report,
        perfil: profile,
        mesReferencia: _selectedMonth,
        incluirDetalhesDiarios: _includeDailyDetails,
      );
      final nomeArquivo = ServicoRelatorioPdf.nomeArquivoMensal(_selectedMonth);
      await widget.appState.salvarPdfNoDrive(
        nomeArquivo: nomeArquivo,
        bytesPdf: bytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'PDF salvo na pasta RotaFlow/Relatorios ($nomeArquivo)!',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ErroGoogleDrive catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(erro.mensagem),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível salvar o PDF no Drive: $erro'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _enviandoPdfDrive = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = widget.appState.profile;
    final monthShifts = _shiftsForMonth();

    final selectedShifts = monthShifts
        .where((shift) => !_deselectedShiftIds.contains(shift.id))
        .toList();

    final report = ShiftCalculator.calculatePeriod(selectedShifts, profile);
    final message = ReportFormatter.buildWhatsAppReport(
      report: report,
      profile: profile,
      monthDate: _selectedMonth,
      includeDailyDetails: _includeDailyDetails,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Relatório Mensal')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Mês anterior',
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      ReportFormatter.monthLabel(_selectedMonth),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próximo mês',
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total a receber (${report.totalDays} dias)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatters.currency(report.grandTotalPay),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      _SummaryItem(
                        label: 'KM percorridos',
                        value: AppFormatters.km(report.totalDistanceKm),
                      ),
                      _SummaryItem(
                        label: 'Horas extras',
                        value: AppFormatters.duration(
                          report.totalOvertimeDuration,
                        ),
                      ),
                      _SummaryItem(
                        label: 'Valor extras',
                        value: AppFormatters.currency(report.totalOvertimePay),
                      ),
                      _SummaryItem(
                        label: 'Contrato',
                        value: AppFormatters.currency(report.contractValue),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dias do mês (${selectedShifts.length}/${monthShifts.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (monthShifts.isNotEmpty) ...[
                TextButton(
                  onPressed: () {
                    setState(() {
                      for (final s in monthShifts) {
                        _deselectedShiftIds.remove(s.id);
                      }
                    });
                  },
                  child: const Text('Todos'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      for (final s in monthShifts) {
                        _deselectedShiftIds.add(s.id);
                      }
                    });
                  },
                  child: const Text('Limpar'),
                ),
              ],
            ],
          ),
          if (monthShifts.isEmpty)
            Card(
              elevation: 0,
              color: colors.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Nenhuma jornada registrada em ${ReportFormatter.monthLabel(_selectedMonth)}.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...monthShifts.map((shift) {
              final summary = ShiftCalculator.calculateShift(shift, profile);
              final isSelected = !_deselectedShiftIds.contains(shift.id);
              return CheckboxListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                value: isSelected,
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _deselectedShiftIds.remove(shift.id);
                    } else {
                      _deselectedShiftIds.add(shift.id);
                    }
                  });
                },
                title: Text(
                  '${AppFormatters.date(shift.startTime)}  •  '
                  '${!shift.usouMoto ? 'Sem KM (carro)' : (shift.usouAmbosVeiculos ? '${AppFormatters.km(summary.distanceKm)} (moto)' : AppFormatters.km(summary.distanceKm))}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Trabalhado: ${AppFormatters.duration(summary.workedDuration)}  •  '
                  'Extra: ${AppFormatters.duration(summary.overtimeDuration)}',
                ),
              );
            }),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Incluir resumo dia a dia na mensagem'),
            value: _includeDailyDetails,
            onChanged: (value) {
              setState(() => _includeDailyDetails = value);
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Prévia para WhatsApp',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: SelectableText(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _shareReport(message),
            icon: const Icon(Icons.share_outlined, size: 24),
            label: const Text('Compartilhar no WhatsApp'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
              textStyle: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: _enviandoPdfDrive
                ? null
                : () => _salvarPdfNoDrive(report: report, profile: profile),
            icon: _enviandoPdfDrive
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_outlined, size: 22),
            label: Text(
              _enviandoPdfDrive
                  ? 'Salvando no Drive...'
                  : 'Salvar PDF no Drive',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _gerandoPdf
                ? null
                : () => _compartilharPdf(report: report, profile: profile),
            icon: _gerandoPdf
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 22),
            label: Text(_gerandoPdf ? 'Gerando PDF...' : 'Compartilhar PDF'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: _enviandoPdfDrive
                ? null
                : () => _salvarPdfNoDrive(report: report, profile: profile),
            icon: _enviandoPdfDrive
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_outlined, size: 22),
            label: Text(
              _enviandoPdfDrive
                  ? 'Salvando no Drive...'
                  : 'Salvar PDF no Drive',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _copyReport(message),
            icon: const Icon(Icons.copy_outlined, size: 22),
            label: const Text('Copiar texto'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onPrimaryContainer.withValues(alpha: 0.8),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            color: colors.onPrimaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
