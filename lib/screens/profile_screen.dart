import 'package:flutter/material.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/services/servico_google_drive.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:rotaflow/utils/formatters.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _driverNameController;
  late final TextEditingController _motoPlateController;
  late final TextEditingController _carPlateController;
  late final TextEditingController _thresholdHoursController;
  late final TextEditingController _thresholdMinutesController;
  late final TextEditingController _contractValueController;
  late final TextEditingController _overtimeRateController;

  late String _workPeriodStart;
  late String _workPeriodEnd;
  late OvertimeRuleType _overtimeRuleType;
  late String _overtimeStartTime;
  late VehicleType _defaultVehicleType;
  late bool _deductStops;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.appState.profile;
    _driverNameController = TextEditingController(text: p.driverName);
    _motoPlateController = TextEditingController(text: p.vehicleInfo);
    _carPlateController = TextEditingController(text: p.carPlate);
    _thresholdHoursController = TextEditingController(
      text: '${p.overtimeThresholdMinutes ~/ 60}',
    );
    _thresholdMinutesController = TextEditingController(
      text: '${p.overtimeThresholdMinutes % 60}',
    );
    _contractValueController = TextEditingController(
      text: p.monthlyContractValue > 0
          ? p.monthlyContractValue.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _overtimeRateController = TextEditingController(
      text: p.overtimeHourlyRate > 0
          ? p.overtimeHourlyRate.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _workPeriodStart = p.workPeriodStart;
    _workPeriodEnd = p.workPeriodEnd;
    _overtimeRuleType = p.overtimeRuleType;
    _overtimeStartTime = p.overtimeStartTime;
    _defaultVehicleType = p.defaultVehicleType;
    _deductStops = p.deductStopsFromWorkedTime;
  }

  void _aplicarPerfilNosCampos(UserProfile p) {
    _driverNameController.text = p.driverName;
    _motoPlateController.text = p.vehicleInfo;
    _carPlateController.text = p.carPlate;
    _thresholdHoursController.text = '${p.overtimeThresholdMinutes ~/ 60}';
    _thresholdMinutesController.text = '${p.overtimeThresholdMinutes % 60}';
    _contractValueController.text = p.monthlyContractValue > 0
        ? p.monthlyContractValue.toStringAsFixed(2).replaceAll('.', ',')
        : '';
    _overtimeRateController.text = p.overtimeHourlyRate > 0
        ? p.overtimeHourlyRate.toStringAsFixed(2).replaceAll('.', ',')
        : '';
    setState(() {
      _workPeriodStart = p.workPeriodStart;
      _workPeriodEnd = p.workPeriodEnd;
      _overtimeRuleType = p.overtimeRuleType;
      _overtimeStartTime = p.overtimeStartTime;
      _defaultVehicleType = p.defaultVehicleType;
      _deductStops = p.deductStopsFromWorkedTime;
    });
  }

  void _mostrarAviso(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _conectarDrive() async {
    try {
      final conta = await widget.appState.conectarGoogleDrive();
      _mostrarAviso('Conta conectada: ${conta.email}');
    } on ErroGoogleDrive catch (erro) {
      _mostrarAviso(erro.mensagem);
    } catch (_) {
      _mostrarAviso('Não foi possível conectar ao Google Drive.');
    }
  }

  Future<void> _sincronizarDrive() async {
    try {
      await widget.appState.sincronizarBackupDrive();
      _mostrarAviso('Backup salvo no Google Drive com sucesso!');
    } on ErroGoogleDrive catch (erro) {
      _mostrarAviso(erro.mensagem);
    } catch (_) {
      _mostrarAviso('Erro ao enviar backup para o Google Drive.');
    }
  }

  Future<void> _confirmarERestaurarDrive() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurar do Google Drive?'),
        content: const Text(
          'Isso vai substituir as rotas e configurações deste aparelho '
          'pelo último backup salvo na pasta RotaFlow do seu Google Drive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      final resultado = await widget.appState.restaurarBackupDrive();
      _aplicarPerfilNosCampos(widget.appState.profile);
      _mostrarAviso(
        'Restauração concluída! ${resultado.totalJornadas} jornada(s) recuperada(s).',
      );
    } on ErroGoogleDrive catch (erro) {
      _mostrarAviso(erro.mensagem);
    } catch (erro) {
      _mostrarAviso('Não foi possível restaurar o backup: $erro');
    }
  }

  Future<void> _desconectarDrive() async {
    await widget.appState.desconectarGoogleDrive();
    _mostrarAviso('Conta Google desconectada deste aparelho.');
  }

  @override
  void dispose() {
    _driverNameController.dispose();
    _motoPlateController.dispose();
    _carPlateController.dispose();
    _thresholdHoursController.dispose();
    _thresholdMinutesController.dispose();
    _contractValueController.dispose();
    _overtimeRateController.dispose();
    super.dispose();
  }

  TimeOfDay _parseTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 8 : 8;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Duration _workPeriodDuration() {
    final start = _parseTimeOfDay(_workPeriodStart);
    final end = _parseTimeOfDay(_workPeriodEnd);
    var diffMinutes =
        (end.hour * 60 + end.minute) - (start.hour * 60 + start.minute);
    if (diffMinutes <= 0) diffMinutes += 24 * 60;
    return Duration(minutes: diffMinutes);
  }

  void _applyPeriodToOvertimeThreshold() {
    final duration = _workPeriodDuration();
    setState(() {
      _thresholdHoursController.text = '${duration.inHours}';
      _thresholdMinutesController.text = '${duration.inMinutes % 60}';
    });
  }

  Future<void> _pickPeriodTime({required bool isStart}) async {
    final initial = _parseTimeOfDay(
      isStart ? _workPeriodStart : _workPeriodEnd,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: isStart ? 'Início do turno' : 'Fim do turno',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _workPeriodStart = _formatTimeOfDay(picked);
      } else {
        _workPeriodEnd = _formatTimeOfDay(picked);
      }
    });
  }

  Future<void> _pickOvertimeStartTime() async {
    final initial = _parseTimeOfDay(_overtimeStartTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Horário de início da hora extra',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked == null) return;
    setState(() {
      _overtimeStartTime = _formatTimeOfDay(picked);
    });
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final hours = int.tryParse(_thresholdHoursController.text.trim()) ?? 0;
    final minutes = int.tryParse(_thresholdMinutesController.text.trim()) ?? 0;
    final contractValue =
        AppFormatters.parseDecimal(_contractValueController.text) ?? 0.0;
    final overtimeRate =
        AppFormatters.parseDecimal(_overtimeRateController.text) ?? 0.0;

    final updated = UserProfile(
      driverName: _driverNameController.text.trim(),
      vehicleInfo: _motoPlateController.text.trim().toUpperCase(),
      carPlate: _carPlateController.text.trim().toUpperCase(),
      defaultVehicleType: _defaultVehicleType,
      workPeriodStart: _workPeriodStart,
      workPeriodEnd: _workPeriodEnd,
      overtimeRuleType: _overtimeRuleType,
      overtimeStartTime: _overtimeStartTime,
      overtimeThresholdMinutes: (hours * 60) + minutes,
      overtimeHourlyRate: overtimeRate,
      monthlyContractValue: contractValue,
      deductStopsFromWorkedTime: _deductStops,
      cabecalhoServico: widget.appState.profile.cabecalhoServico,
    );

    setState(() => _saving = true);
    await widget.appState.saveProfile(updated);
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Configurações do perfil salvas com sucesso!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = widget.appState.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil e Configurações')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _SummaryBanner(profile: saved),
            const SizedBox(height: 16),
            _DriveBackupCard(
              appState: widget.appState,
              onConectar: _conectarDrive,
              onSincronizar: _sincronizarDrive,
              onRestaurar: _confirmarERestaurarDrive,
              onDesconectar: _desconectarDrive,
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Motorista e Veículo',
              subtitle: 'Opcional — aparece no cabeçalho do relatório mensal.',
              icon: Icons.badge_outlined,
              children: [
                TextFormField(
                  controller: _driverNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nome do motorista',
                    hintText: 'Ex.: Carlos Silva',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<VehicleType>(
                  segments: const [
                    ButtonSegment(
                      value: VehicleType.moto,
                      icon: Icon(Icons.two_wheeler),
                      label: Text('Moto (conta KM)'),
                    ),
                    ButtonSegment(
                      value: VehicleType.carro,
                      icon: Icon(Icons.directions_car),
                      label: Text('Carro (sem KM)'),
                    ),
                  ],
                  selected: {_defaultVehicleType},
                  onSelectionChanged: (selection) {
                    setState(() => _defaultVehicleType = selection.first);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _motoPlateController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Placa da Moto',
                    hintText: 'Ex.: ABC1D23 (usada direto ao iniciar de moto)',
                    prefixIcon: Icon(Icons.two_wheeler),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _carPlateController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Placa do Carro (opcional)',
                    hintText:
                        'Ex.: XYZ9E88 (usada direto ao iniciar/trocar p/ carro)',
                    prefixIcon: Icon(Icons.directions_car),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Período de Trabalho e Hora Extra',
              subtitle:
                  'Define seu turno padrão e a partir de quantas horas conta hora extra.',
              icon: Icons.schedule_outlined,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _TimePickerTile(
                        label: 'Início do turno',
                        value: _workPeriodStart,
                        onTap: () => _pickPeriodTime(isStart: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimePickerTile(
                        label: 'Fim do turno',
                        value: _workPeriodEnd,
                        onTap: () => _pickPeriodTime(isStart: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Como calcular hora extra:',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                SegmentedButton<OvertimeRuleType>(
                  segments: const [
                    ButtonSegment(
                      value: OvertimeRuleType.afterTime,
                      icon: Icon(Icons.access_time),
                      label: Text('Por horário'),
                    ),
                    ButtonSegment(
                      value: OvertimeRuleType.afterDuration,
                      icon: Icon(Icons.timelapse),
                      label: Text('Por horas'),
                    ),
                  ],
                  selected: {_overtimeRuleType},
                  onSelectionChanged: (selection) {
                    setState(() => _overtimeRuleType = selection.first);
                  },
                ),
                const SizedBox(height: 12),
                if (_overtimeRuleType == OvertimeRuleType.afterTime) ...[
                  _TimePickerTile(
                    label: 'Hora extra começa às',
                    value: _overtimeStartTime,
                    onTap: _pickOvertimeStartTime,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() => _overtimeStartTime = _workPeriodEnd);
                      },
                      child: Text('Usar fim do turno ($_workPeriodEnd)'),
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Expediente total: ${AppFormatters.duration(_workPeriodDuration())}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _applyPeriodToOvertimeThreshold,
                        child: const Text('Usar como limite'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _thresholdHoursController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Horas',
                            hintText: '8',
                            suffixText: 'h',
                          ),
                          validator: (value) {
                            final parsed = int.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed < 0 || parsed > 24) {
                              return '0 a 24';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _thresholdMinutesController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Minutos',
                            hintText: '0',
                            suffixText: 'min',
                          ),
                          validator: (value) {
                            final parsed = int.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed < 0 || parsed > 59) {
                              return '0 a 59';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Descontar paradas da jornada'),
                  subtitle: const Text(
                    'Se ativado, o tempo de almoço/paradas não entra como hora trabalhada.',
                  ),
                  value: _deductStops,
                  onChanged: (value) => setState(() => _deductStops = value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Valores do Contrato',
              subtitle:
                  'Usados para calcular o total mensal (contrato + horas extras).',
              icon: Icons.payments_outlined,
              children: [
                TextFormField(
                  controller: _contractValueController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Valor do contrato mensal',
                    hintText: 'Ex.: 4500,00',
                    prefixText: 'R\$ ',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final parsed = AppFormatters.parseDecimal(value);
                    if (parsed == null || parsed < 0) {
                      return 'Informe um valor válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _overtimeRateController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Valor da hora extra',
                    hintText: 'Ex.: 35,00',
                    prefixText: 'R\$ ',
                    suffixText: '/hora',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final parsed = AppFormatters.parseDecimal(value);
                    if (parsed == null || parsed < 0) {
                      return 'Informe um valor válido';
                    }
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _saveProfile,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined, size: 24),
              label: const Text('Salvar configurações'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: colorScheme.primaryContainer,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, color: colorScheme.onPrimaryContainer),
                const SizedBox(width: 8),
                Text(
                  'Resumo salvo',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Turno: ${profile.workPeriodStart} às ${profile.workPeriodEnd}  •  '
              'Hora extra ${profile.overtimeRuleLabel}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Contrato: ${AppFormatters.currency(profile.monthlyContractValue)}  •  '
              'Hora extra: ${AppFormatters.currency(profile.overtimeHourlyRate)}/h',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _TimePickerTile extends StatelessWidget {
  const _TimePickerTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.access_time_outlined, size: 20),
        ),
        child: Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DriveBackupCard extends StatelessWidget {
  const _DriveBackupCard({
    required this.appState,
    required this.onConectar,
    required this.onSincronizar,
    required this.onRestaurar,
    required this.onDesconectar,
  });

  final AppState appState;
  final VoidCallback onConectar;
  final VoidCallback onSincronizar;
  final VoidCallback onRestaurar;
  final VoidCallback onDesconectar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final conta = appState.contaDrive;
    final ultimoSync = appState.ultimoSyncDrive;
    final sincronizando = appState.sincronizandoDrive;

    final textoUltimoSync = ultimoSync == null
        ? 'Ainda não sincronizado neste aparelho'
        : 'Último backup: ${AppFormatters.date(ultimoSync)} às ${AppFormatters.time(ultimoSync)}';

    return _SectionCard(
      title: 'Backup no Google Drive',
      subtitle:
          'Salve suas rotas e configurações na nuvem para nunca perder ao trocar de celular.',
      icon: Icons.cloud_done_outlined,
      children: [
        if (conta == null) ...[
          Text(
            'Nenhuma conta Google conectada.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: sincronizando ? null : onConectar,
            icon: sincronizando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.login_outlined),
            label: Text(
              sincronizando ? 'Conectando...' : 'Conectar Google Drive',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ] else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        conta.email,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  textoUltimoSync,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (appState.syncPendente) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Há alterações novas aguardando sincronização.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.tertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: sincronizando ? null : onSincronizar,
            icon: sincronizando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(
              sincronizando ? 'Sincronizando...' : 'Sincronizar agora',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: sincronizando ? null : onRestaurar,
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text('Restaurar do Drive'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: sincronizando ? null : onDesconectar,
              child: const Text('Desconectar conta'),
            ),
          ),
        ],
      ],
    );
  }
}
