import 'package:flutter/material.dart';
import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/utils/formatters.dart';

class StopEditorDialog extends StatefulWidget {
  const StopEditorDialog({
    super.key,
    this.initialStop,
    required this.shiftDate,
    this.recentCompanies = const [],
    this.recentPlates = const [],
    this.previousVehicleType = VehicleType.moto,
  });

  final RouteStop? initialStop;
  final DateTime shiftDate;
  final List<String> recentCompanies;
  final List<String> recentPlates;
  final VehicleType previousVehicleType;

  static Future<RouteStop?> show(
    BuildContext context, {
    RouteStop? initialStop,
    required DateTime shiftDate,
    List<String> recentCompanies = const [],
    List<String> recentPlates = const [],
    VehicleType previousVehicleType = VehicleType.moto,
  }) {
    return showDialog<RouteStop>(
      context: context,
      builder: (context) => StopEditorDialog(
        initialStop: initialStop,
        shiftDate: shiftDate,
        recentCompanies: recentCompanies,
        recentPlates: recentPlates,
        previousVehicleType: previousVehicleType,
      ),
    );
  }

  @override
  State<StopEditorDialog> createState() => _StopEditorDialogState();
}

class _StopEditorDialogState extends State<StopEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _startTime;
  late DateTime? _endTime;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;
  late bool _isPersonalBreak;

  late bool _switchVehicle;
  late VehicleType _newVehicleType;
  late final TextEditingController _newPlateController;
  late final TextEditingController _prevEndKmController;
  late final TextEditingController _newStartKmController;

  @override
  void initState() {
    super.initState();
    final stop = widget.initialStop;
    final base = widget.shiftDate;
    _startTime =
        stop?.startTime ?? DateTime(base.year, base.month, base.day, 9, 0);
    _endTime = stop?.endTime ??
        (stop == null ? _startTime.add(const Duration(minutes: 30)) : null);
    _locationController = TextEditingController(text: stop?.reason ?? '');
    _notesController = TextEditingController(text: stop?.notes ?? '');
    _isPersonalBreak = stop == null ? false : stop.deductFromWorkedTime != false;

    _switchVehicle = stop?.switchedToVehicleType != null;
    _newVehicleType = stop?.switchedToVehicleType ??
        (widget.previousVehicleType == VehicleType.moto
            ? VehicleType.carro
            : VehicleType.moto);
    _newPlateController =
        TextEditingController(text: stop?.switchedToVehiclePlate ?? '');
    _prevEndKmController = TextEditingController(
      text: stop?.previousVehicleEndOdometerKm != null
          ? stop!.previousVehicleEndOdometerKm!
              .toStringAsFixed(1)
              .replaceAll('.', ',')
          : '',
    );
    _newStartKmController = TextEditingController(
      text: stop?.newVehicleStartOdometerKm != null
          ? stop!.newVehicleStartOdometerKm!
              .toStringAsFixed(1)
              .replaceAll('.', ',')
          : '',
    );
  }

  @override
  void dispose() {
    _locationController.dispose();
    _notesController.dispose();
    _newPlateController.dispose();
    _prevEndKmController.dispose();
    _newStartKmController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startTime : (_endTime ?? _startTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: isStart ? 'Horário de chegada' : 'Horário de saída',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked == null) return;

    setState(() {
      final updated = DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      );
      if (isStart) {
        _startTime = updated;
      } else {
        _endTime = updated.isBefore(_startTime)
            ? updated.add(const Duration(days: 1))
            : updated;
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final effectiveEnd = _endTime != null && _endTime!.isBefore(_startTime)
        ? _endTime!.add(const Duration(days: 1))
        : _endTime;

    final stop = RouteStop(
      id: widget.initialStop?.id ??
          'stop_${DateTime.now().microsecondsSinceEpoch}',
      startTime: _startTime,
      endTime: effectiveEnd,
      reason: _locationController.text.trim(),
      notes: _notesController.text.trim(),
      deductFromWorkedTime: _isPersonalBreak ? null : false,
      switchedToVehicleType: _switchVehicle ? _newVehicleType : null,
      switchedToVehiclePlate: _switchVehicle
          ? _newPlateController.text.trim().toUpperCase()
          : null,
      previousVehicleEndOdometerKm:
          _switchVehicle && widget.previousVehicleType.tracksKm
              ? AppFormatters.parseDecimal(_prevEndKmController.text)
              : null,
      newVehicleStartOdometerKm: _switchVehicle && _newVehicleType.tracksKm
          ? AppFormatters.parseDecimal(_newStartKmController.text)
          : null,
    );
    Navigator.of(context).pop(stop);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialStop != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar parada / empresa' : 'Registrar parada'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _locationController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Empresa ou local',
                  hintText: 'Ex.: Rolatel, Radial, Almoço...',
                  prefixIcon: Icon(Icons.business_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o nome da empresa ou local';
                  }
                  return null;
                },
              ),
              if (widget.recentCompanies.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: widget.recentCompanies.map((company) {
                    return ActionChip(
                      label: Text(company),
                      onPressed: () {
                        setState(() {
                          _locationController.text = company;
                          _isPersonalBreak = company.toLowerCase() == 'almoço';
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: true),
                      icon: const Icon(Icons.login, size: 18),
                      label: Text('Chegada: ${AppFormatters.time(_startTime)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: false),
                      icon: const Icon(Icons.logout, size: 18),
                      label: Text(
                        _endTime == null
                            ? 'No local'
                            : 'Saída: ${AppFormatters.time(_endTime!)}',
                      ),
                    ),
                  ),
                ],
              ),
              if (_endTime != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() => _endTime = null),
                    child: const Text('Ainda estou no local'),
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('É pausa pessoal (ex.: almoço)'),
                subtitle: const Text(
                  'Desmarcado = serviço em empresa (conta como hora trabalhada).',
                ),
                value: _isPersonalBreak,
                onChanged: (value) => setState(() => _isPersonalBreak = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Trocar de veículo nesta parada'),
                subtitle: const Text(
                  'Carro não conta KM; Moto contabiliza KM.',
                ),
                value: _switchVehicle,
                onChanged: (value) => setState(() => _switchVehicle = value),
              ),
              if (_switchVehicle) ...[
                const SizedBox(height: 8),
                SegmentedButton<VehicleType>(
                  segments: const [
                    ButtonSegment(
                      value: VehicleType.moto,
                      icon: Icon(Icons.two_wheeler),
                      label: Text('Moto'),
                    ),
                    ButtonSegment(
                      value: VehicleType.carro,
                      icon: Icon(Icons.directions_car),
                      label: Text('Carro'),
                    ),
                  ],
                  selected: {_newVehicleType},
                  onSelectionChanged: (selection) {
                    setState(() => _newVehicleType = selection.first);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _newPlateController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Placa do novo veículo',
                    hintText: 'Ex.: XYZ9E88',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
                if (widget.recentPlates.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: widget.recentPlates.map((plate) {
                      return ActionChip(
                        label: Text(plate),
                        onPressed: () {
                          _newPlateController.text = plate;
                        },
                      );
                    }).toList(),
                  ),
                ],
                if (widget.previousVehicleType.tracksKm) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _prevEndKmController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'KM final da moto anterior',
                      suffixText: 'km',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final parsed = AppFormatters.parseDecimal(value);
                      if (parsed == null || parsed < 0) return 'KM inválido';
                      return null;
                    },
                  ),
                ],
                if (_newVehicleType.tracksKm) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _newStartKmController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'KM inicial da nova moto',
                      suffixText: 'km',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final parsed = AppFormatters.parseDecimal(value);
                      if (parsed == null || parsed < 0) return 'KM inválido';
                      return null;
                    },
                  ),
                ],
              ],
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class ShiftEditorSheet extends StatefulWidget {
  const ShiftEditorSheet({
    super.key,
    this.initialShift,
    this.recentCompanies = const [],
    this.recentPlates = const [],
    this.defaultVehicleType = VehicleType.moto,
    this.defaultPlate = '',
    this.defaultStartTime = '08:00',
    this.defaultEndTime = '17:00',
  });

  final WorkShift? initialShift;
  final List<String> recentCompanies;
  final List<String> recentPlates;
  final VehicleType defaultVehicleType;
  final String defaultPlate;
  final String defaultStartTime;
  final String defaultEndTime;

  static Future<WorkShift?> show(
    BuildContext context, {
    WorkShift? initialShift,
    List<String> recentCompanies = const [],
    List<String> recentPlates = const [],
    VehicleType defaultVehicleType = VehicleType.moto,
    String defaultPlate = '',
    String defaultStartTime = '08:00',
    String defaultEndTime = '17:00',
  }) {
    return showModalBottomSheet<WorkShift>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ShiftEditorSheet(
        initialShift: initialShift,
        recentCompanies: recentCompanies,
        recentPlates: recentPlates,
        defaultVehicleType: defaultVehicleType,
        defaultPlate: defaultPlate,
        defaultStartTime: defaultStartTime,
        defaultEndTime: defaultEndTime,
      ),
    );
  }

  @override
  State<ShiftEditorSheet> createState() => _ShiftEditorSheetState();
}

class _ShiftEditorSheetState extends State<ShiftEditorSheet> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _date;
  late TimeOfDay _startTime;
  late TimeOfDay? _endTime;
  late VehicleType _vehicleType;
  late final TextEditingController _plateController;
  late final TextEditingController _startKmController;
  late final TextEditingController _endKmController;
  late final TextEditingController _notesController;
  late List<RouteStop> _stops;

  @override
  void initState() {
    super.initState();
    final shift = widget.initialShift;
    final now = DateTime.now();

    if (shift != null) {
      _date = DateTime(
        shift.startTime.year,
        shift.startTime.month,
        shift.startTime.day,
      );
      _startTime = TimeOfDay.fromDateTime(shift.startTime);
      _endTime =
          shift.endTime != null ? TimeOfDay.fromDateTime(shift.endTime!) : null;
      _vehicleType = shift.vehicleType;
      _plateController = TextEditingController(text: shift.vehiclePlate);
      _startKmController = TextEditingController(
        text: shift.startOdometerKm != null
            ? shift.startOdometerKm!.toStringAsFixed(1).replaceAll('.', ',')
            : '',
      );
      _endKmController = TextEditingController(
        text: shift.endOdometerKm != null
            ? shift.endOdometerKm!.toStringAsFixed(1).replaceAll('.', ',')
            : '',
      );
      _notesController = TextEditingController(text: shift.notes);
      _stops = List<RouteStop>.from(shift.stops);
    } else {
      _date = DateTime(now.year, now.month, now.day);
      _startTime = _parseTimeOfDay(widget.defaultStartTime, fallbackHour: 8);
      _endTime = _parseTimeOfDay(widget.defaultEndTime, fallbackHour: 17);
      _vehicleType = widget.defaultVehicleType;
      _plateController = TextEditingController(text: widget.defaultPlate);
      _startKmController = TextEditingController();
      _endKmController = TextEditingController();
      _notesController = TextEditingController();
      _stops = [];
    }
  }

  TimeOfDay _parseTimeOfDay(String hhmm, {required int fallbackHour}) {
    final parts = hhmm.split(':');
    final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? fallbackHour : fallbackHour;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  @override
  void dispose() {
    _plateController.dispose();
    _startKmController.dispose();
    _endKmController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  VehicleType _vehicleBeforeStopIndex(int? index) {
    var current = _vehicleType;
    final limit = index ?? _stops.length;
    for (var i = 0; i < limit; i++) {
      final switched = _stops[i].switchedToVehicleType;
      if (switched != null) current = switched;
    }
    return current;
  }

  VehicleType get _finalVehicleType => _vehicleBeforeStopIndex(null);

  bool get _temTrechoMotoEmAberto {
    final previa = WorkShift(
      id: 'preview',
      startTime: _combineDateAndTime(_date, _startTime),
      vehicleType: _vehicleType,
      vehiclePlate: _plateController.text.trim().toUpperCase(),
      startOdometerKm: _vehicleType.tracksKm
          ? AppFormatters.parseDecimal(_startKmController.text)
          : null,
      stops: _stops,
    );
    return previa.kmInicialMotoEmAberto != null;
  }

  DateTime _combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Data da jornada',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart
        ? _startTime
        : (_endTime ?? const TimeOfDay(hour: 18, minute: 0));
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: isStart ? 'Hora de início' : 'Hora de término',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  Future<void> _addOrEditStop({RouteStop? existing, int? index}) async {
    final result = await StopEditorDialog.show(
      context,
      initialStop: existing,
      shiftDate: _date,
      recentCompanies: widget.recentCompanies,
      recentPlates: widget.recentPlates,
      previousVehicleType: _vehicleBeforeStopIndex(index),
    );
    if (result == null) return;
    setState(() {
      if (index != null) {
        _stops[index] = result;
      } else {
        _stops.add(result);
      }
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final startDt = _combineDateAndTime(_date, _startTime);
    DateTime? endDt;
    if (_endTime != null) {
      endDt = _combineDateAndTime(_date, _endTime!);
      if (endDt.isBefore(startDt)) {
        endDt = endDt.add(const Duration(days: 1));
      }
    }

    final startKm = _vehicleType.tracksKm
        ? AppFormatters.parseDecimal(_startKmController.text)
        : null;
    final podeTerKmFinalMoto =
        _finalVehicleType.tracksKm || _temTrechoMotoEmAberto;
    final endKm = podeTerKmFinalMoto
        ? AppFormatters.parseDecimal(_endKmController.text)
        : null;

    final shift = WorkShift(
      id: widget.initialShift?.id ??
          'shift_${DateTime.now().microsecondsSinceEpoch}',
      startTime: startDt,
      endTime: endDt,
      vehicleType: _vehicleType,
      vehiclePlate: _plateController.text.trim().toUpperCase(),
      startOdometerKm: startKm,
      endOdometerKm: endKm,
      stops: _stops,
      notes: _notesController.text.trim(),
    );

    Navigator.of(context).pop(shift);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialShift != null;
    final showStartKm = _vehicleType.tracksKm;
    final showEndKm = _finalVehicleType.tracksKm || _temTrechoMotoEmAberto;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (context, scrollController) {
          return Form(
            key: _formKey,
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEditing ? 'Editar jornada' : 'Lançar jornada manual',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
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
                  selected: {_vehicleType},
                  onSelectionChanged: (selection) {
                    setState(() => _vehicleType = selection.first);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _plateController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Placa do veículo inicial (opcional)',
                    hintText: 'Ex.: ABC1D23',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('Data: ${AppFormatters.date(_date)}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickTime(isStart: true),
                        icon: const Icon(Icons.login_outlined),
                        label: Text(
                          'Início: ${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickTime(isStart: false),
                        icon: const Icon(Icons.logout_outlined),
                        label: Text(
                          _endTime == null
                              ? 'Em andamento'
                              : 'Fim: ${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}',
                        ),
                      ),
                    ),
                  ],
                ),
                if (_endTime != null && widget.initialShift?.isOngoing == true)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setState(() => _endTime = null),
                      child: const Text('Manter em andamento'),
                    ),
                  ),
                if (showStartKm || showEndKm) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (showStartKm)
                        Expanded(
                          child: TextFormField(
                            controller: _startKmController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'KM inicial (moto)',
                              hintText: 'Ex.: 45210',
                              suffixText: 'km',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return null;
                              }
                              final parsed = AppFormatters.parseDecimal(value);
                              if (parsed == null || parsed < 0) {
                                return 'KM inválido';
                              }
                              return null;
                            },
                          ),
                        ),
                      if (showStartKm && showEndKm) const SizedBox(width: 12),
                      if (showEndKm)
                        Expanded(
                          child: TextFormField(
                            controller: _endKmController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'KM final (moto)',
                              hintText: 'Ex.: 45390',
                              suffixText: 'km',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return null;
                              }
                              final parsed = AppFormatters.parseDecimal(value);
                              if (parsed == null || parsed < 0) {
                                return 'KM inválido';
                              }
                              return null;
                            },
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Empresas / Paradas (${_stops.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _addOrEditStop(),
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar'),
                    ),
                  ],
                ),
                if (_stops.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Nenhuma chegada/parada registrada neste dia.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ..._stops.asMap().entries.map((entry) {
                    final index = entry.key;
                    final stop = entry.value;
                    final endLabel = stop.endTime != null
                        ? 'Saída ${AppFormatters.time(stop.endTime!)}'
                        : 'no local';
                    final switchLabel = stop.switchedToVehicleType != null
                        ? ' • Troca p/ ${stop.switchedToVehicleType!.label}'
                            '${(stop.switchedToVehiclePlate ?? '').isNotEmpty ? ' (${stop.switchedToVehiclePlate})' : ''}'
                        : '';
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      color: theme.colorScheme.surfaceContainerLow,
                      child: ListTile(
                        dense: true,
                        title: Text(
                          stop.reason,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Chegada ${AppFormatters.time(stop.startTime)} • $endLabel$switchLabel',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _addOrEditStop(
                                existing: stop,
                                index: index,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () {
                                setState(() => _stops.removeAt(index));
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Observações do dia (opcional)',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Salvar jornada'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
