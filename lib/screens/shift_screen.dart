import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/shift_calculator.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:rotaflow/utils/formatters.dart';
import 'package:rotaflow/widgets/shift_editor_sheet.dart';

class ShiftScreen extends StatefulWidget {
  const ShiftScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> with WidgetsBindingObserver {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.appState.activeShift != null) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _startShift() async {
    final profile = widget.appState.profile;
    final recentPlates = widget.appState.recentPlates;
    var vehicleType = profile.defaultVehicleType;
    var savedPlate = profile.plateFor(vehicleType);
    var editingPlate = savedPlate.isEmpty;
    final plateController = TextEditingController(text: savedPlate);
    final kmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Iniciar jornada'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (profile.driverName.trim().isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.person_outline, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Motorista: ${profile.driverName.trim()}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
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
                    selected: {vehicleType},
                    onSelectionChanged: (selection) {
                      setDialogState(() {
                        vehicleType = selection.first;
                        savedPlate = profile.plateFor(vehicleType);
                        plateController.text = savedPlate;
                        editingPlate = savedPlate.isEmpty;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (!editingPlate && savedPlate.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.pin_outlined, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Placa do perfil: $savedPlate',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setDialogState(() => editingPlate = true);
                            },
                            child: const Text('Trocar'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    TextFormField(
                      controller: plateController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Placa do veículo (opcional)',
                        hintText: 'Ex.: ABC1D23',
                        prefixIcon: Icon(Icons.pin_outlined),
                      ),
                    ),
                    if (recentPlates.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: recentPlates.map((plate) {
                          return ActionChip(
                            label: Text(plate),
                            onPressed: () {
                              plateController.text = plate;
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                  if (vehicleType.tracksKm) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: kmController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Hodômetro inicial (moto)',
                        hintText: 'Opcional (ex.: 45210)',
                        suffixText: 'km',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final parsed = AppFormatters.parseDecimal(value);
                        if (parsed == null || parsed < 0) {
                          return 'Informe um KM válido';
                        }
                        return null;
                      },
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Text(
                      'Rota de carro não contabiliza KM.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          actions: [
            SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: () {
                      if (formKey.currentState?.validate() ?? false) {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Text('Iniciar'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(fontSize: 16),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final startKm = vehicleType.tracksKm
        ? AppFormatters.parseDecimal(kmController.text)
        : null;
    final shift = WorkShift(
      id: 'shift_${DateTime.now().microsecondsSinceEpoch}',
      startTime: DateTime.now(),
      vehicleType: vehicleType,
      vehiclePlate: plateController.text.trim().toUpperCase(),
      startOdometerKm: startKm,
    );
    await widget.appState.upsertShift(shift);
  }

  Future<void> _finishShift(WorkShift shift) async {
    double? endKm = shift.endOdometerKm;
    final kmInicialAberto = shift.kmInicialMotoEmAberto;
    final precisaPedirKmFinalMoto =
        shift.currentVehicleType.tracksKm || kmInicialAberto != null;

    if (precisaPedirKmFinalMoto) {
      final minKm = shift.currentSegmentStartKm ?? kmInicialAberto;
      final encerrandoDeCarroComMotoAberta =
          !shift.currentVehicleType.tracksKm && kmInicialAberto != null;
      final kmController = TextEditingController(
        text: endKm != null
            ? endKm.toStringAsFixed(1).replaceAll('.', ',')
            : '',
      );
      final formKey = GlobalKey<FormState>();

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Encerrar jornada'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (encerrandoDeCarroComMotoAberta) ...[
                  Text(
                    'Você rodou de moto hoje (KM inicial: ${AppFormatters.km(kmInicialAberto)}). '
                    'Informe o KM final da moto para contabilizar essa quilometragem.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                ] else if (minKm != null) ...[
                  Text(
                    'KM inicial da moto: ${AppFormatters.km(minKm)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                ],
                TextFormField(
                  controller: kmController,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Hodômetro final da moto',
                    hintText: 'Ex.: 45390',
                    suffixText: 'km',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final parsed = AppFormatters.parseDecimal(value);
                    if (parsed == null || parsed < 0) {
                      return 'Informe um KM válido';
                    }
                    if (minKm != null && parsed < minKm) {
                      return 'KM final menor que inicial (${AppFormatters.km(minKm)})';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          actions: [
            SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: () {
                      if (formKey.currentState?.validate() ?? false) {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Text('Encerrar'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(fontSize: 16),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      final parsedEndKm = AppFormatters.parseDecimal(kmController.text);
      if (parsedEndKm != null) {
        endKm = parsedEndKm;
      }
    }

    final now = DateTime.now();
    final updatedStops = shift.stops.map((stop) {
      return stop.isOngoing ? stop.copyWith(endTime: now) : stop;
    }).toList();

    final completed = shift.copyWith(
      endTime: now,
      endOdometerKm: endKm,
      stops: updatedStops,
    );
    await widget.appState.upsertShift(completed);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Jornada encerrada e salva no histórico!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _markArrival(WorkShift shift) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final recent = widget.appState.recentCompanies;
    var isBreak = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Marcar chegada'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome da empresa ou local',
                      hintText: 'Ex.: Rolatel, Radial...',
                      prefixIcon: Icon(Icons.business_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Digite o nome da empresa';
                      }
                      return null;
                    },
                  ),
                  if (recent.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: recent.map((company) {
                        return ActionChip(
                          label: Text(company),
                          onPressed: () {
                            controller.text = company;
                            setDialogState(() => isBreak = false);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  ActionChip(
                    avatar: const Icon(Icons.restaurant_outlined, size: 18),
                    label: const Text('Pausa / Almoço'),
                    onPressed: () {
                      controller.text = 'Almoço';
                      setDialogState(() => isBreak = true);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pausa pessoal (desconta da jornada)'),
                    value: isBreak,
                    onChanged: (value) {
                      setDialogState(() => isBreak = value);
                    },
                  ),
                ],
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          actions: [
            SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: () {
                      if (formKey.currentState?.validate() ?? false) {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Text('Marcar chegada'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(fontSize: 16),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final stop = RouteStop(
      id: 'stop_${DateTime.now().microsecondsSinceEpoch}',
      startTime: DateTime.now(),
      reason: controller.text.trim(),
      deductFromWorkedTime: isBreak ? null : false,
    );
    await widget.appState.upsertShift(
      shift.copyWith(stops: [...shift.stops, stop]),
    );
  }

  Future<void> _switchVehicleAtStop(WorkShift shift, {RouteStop? stop}) async {
    final profile = widget.appState.profile;
    final currentType = shift.currentVehicleType;
    final minPrevKm = shift.currentSegmentStartKm;
    final kmMotoAberto = shift.kmInicialMotoEmAberto;
    final ultimoKmFechado = shift.ultimoKmFinalMotoFechado;
    var newType =
        currentType == VehicleType.moto ? VehicleType.carro : VehicleType.moto;
    var savedPlate = profile.plateFor(newType);
    var editingPlate = savedPlate.isEmpty;
    final plateController = TextEditingController(text: savedPlate);
    final prevEndKmController = TextEditingController();
    final newStartKmController = TextEditingController();
    final recentPlates = widget.appState.recentPlates;
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            stop != null
                ? 'Trocar veículo (${stop.reason})'
                : 'Trocar veículo',
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Veículo atual: ${currentType.label}'
                    '${shift.currentVehiclePlate.isNotEmpty ? ' (${shift.currentVehiclePlate})' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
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
                    selected: {newType},
                    onSelectionChanged: (selection) {
                      setDialogState(() {
                        newType = selection.first;
                        savedPlate = profile.plateFor(newType);
                        plateController.text = savedPlate;
                        editingPlate = savedPlate.isEmpty;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (!editingPlate && savedPlate.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.pin_outlined, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Placa do perfil: $savedPlate',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setDialogState(() => editingPlate = true);
                            },
                            child: const Text('Trocar'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    TextFormField(
                      controller: plateController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Placa do novo veículo',
                        hintText: 'Ex.: XYZ9E88',
                        prefixIcon: Icon(Icons.pin_outlined),
                      ),
                    ),
                    if (recentPlates.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: recentPlates.map((plate) {
                          return ActionChip(
                            label: Text(plate),
                            onPressed: () {
                              plateController.text = plate;
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                  if (currentType.tracksKm) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: prevEndKmController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'KM final da moto anterior',
                        helperText: minPrevKm != null
                            ? 'KM inicial: ${AppFormatters.km(minPrevKm)}. Se for voltar para a mesma moto, pode informar no fim do dia.'
                            : 'Se for voltar para a mesma moto, pode informar no fim do dia.',
                        helperMaxLines: 2,
                        suffixText: 'km',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final parsed = AppFormatters.parseDecimal(value);
                        if (parsed == null || parsed < 0) {
                          return 'Informe um KM válido';
                        }
                        if (minPrevKm != null && parsed < minPrevKm) {
                          return 'KM final menor que inicial (${AppFormatters.km(minPrevKm)})';
                        }
                        return null;
                      },
                    ),
                  ],
                  if (newType.tracksKm) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: newStartKmController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'KM inicial da moto',
                        hintText: ultimoKmFechado != null
                            ? 'Ex.: ${ultimoKmFechado.toInt()}'
                            : 'Ex.: 45210',
                        helperText: !currentType.tracksKm &&
                                kmMotoAberto != null
                            ? 'KM inicial anterior (${AppFormatters.km(kmMotoAberto)}) será mantido se deixar em branco.'
                            : (!currentType.tracksKm && ultimoKmFechado != null
                                ? 'Se for a mesma moto, continua de ${AppFormatters.km(ultimoKmFechado)} se deixar em branco.'
                                : null),
                        helperMaxLines: 2,
                        suffixText: 'km',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final parsed = AppFormatters.parseDecimal(value);
                        if (parsed == null || parsed < 0) {
                          return 'Informe um KM válido';
                        }
                        return null;
                      },
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    Text(
                      'Trecho de carro não contabiliza KM; os KM da moto continuam separados e preservados.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          actions: [
            SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: () {
                      if (formKey.currentState?.validate() ?? false) {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Text('Confirmar troca'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(fontSize: 16),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final placaNova = plateController.text.trim().toUpperCase();
    final kmFinalAnterior = currentType.tracksKm
        ? AppFormatters.parseDecimal(prevEndKmController.text)
        : null;
    final kmInicialNovo = newType.tracksKm
        ? AppFormatters.parseDecimal(newStartKmController.text)
        : null;

    // Se estamos numa parada que ainda nao teve troca, anexa a troca nela.
    // Caso contrario (fora de parada ou parada ja teve troca), cria um registro
    // de troca instantaneo para nao sobrescrever a troca anterior.
    final List<RouteStop> updatedStops;
    if (stop != null && !stop.hasVehicleSwitch) {
      final updatedStop = stop.copyWith(
        switchedToVehicleType: newType,
        switchedToVehiclePlate: placaNova,
        previousVehicleEndOdometerKm: kmFinalAnterior,
        newVehicleStartOdometerKm: kmInicialNovo,
      );
      updatedStops = shift.stops.map((s) {
        return s.id == stop.id ? updatedStop : s;
      }).toList();
    } else {
      final now = DateTime.now();
      final trocaStop = RouteStop(
        id: 'stop_${now.microsecondsSinceEpoch}',
        startTime: now,
        endTime: now,
        reason: 'Troca de veículo',
        deductFromWorkedTime: false,
        switchedToVehicleType: newType,
        switchedToVehiclePlate: placaNova,
        previousVehicleEndOdometerKm: kmFinalAnterior,
        newVehicleStartOdometerKm: kmInicialNovo,
      );
      updatedStops = [...shift.stops, trocaStop];
    }

    await widget.appState.upsertShift(shift.copyWith(stops: updatedStops));
  }

  Future<void> _markDeparture(WorkShift shift, RouteStop ongoing) async {
    final now = DateTime.now();
    final updatedStops = shift.stops.map((stop) {
      return stop.id == ongoing.id ? stop.copyWith(endTime: now) : stop;
    }).toList();
    await widget.appState.upsertShift(shift.copyWith(stops: updatedStops));
  }

  Future<void> _editShift(WorkShift shift) async {
    final edited = await ShiftEditorSheet.show(
      context,
      initialShift: shift,
      recentCompanies: widget.appState.recentCompanies,
      recentPlates: widget.appState.recentPlates,
      defaultVehicleType: widget.appState.profile.defaultVehicleType,
      defaultPlate:
          widget.appState.profile.plateFor(widget.appState.profile.defaultVehicleType),
      defaultStartTime: widget.appState.profile.workPeriodStart,
      defaultEndTime: widget.appState.profile.workPeriodEnd,
    );
    if (edited != null) {
      await widget.appState.upsertShift(edited);
    }
  }

  Future<void> _addManualShift() async {
    final created = await ShiftEditorSheet.show(
      context,
      recentCompanies: widget.appState.recentCompanies,
      recentPlates: widget.appState.recentPlates,
      defaultVehicleType: widget.appState.profile.defaultVehicleType,
      defaultPlate:
          widget.appState.profile.plateFor(widget.appState.profile.defaultVehicleType),
      defaultStartTime: widget.appState.profile.workPeriodStart,
      defaultEndTime: widget.appState.profile.workPeriodEnd,
    );
    if (created != null) {
      await widget.appState.upsertShift(created);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jornada adicionada ao histórico!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.appState.activeShift;
    final profile = widget.appState.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jornada'),
        actions: [
          if (active != null)
            IconButton(
              tooltip: 'Editar horários e KM',
              onPressed: () => _editShift(active),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: active == null
          ? _IdleShiftView(
              driverName: profile.driverName.trim(),
              defaultVehicleLabel: profile.plateFor(profile.defaultVehicleType).isNotEmpty
                  ? '${profile.defaultVehicleType.label} • ${profile.plateFor(profile.defaultVehicleType)}'
                  : profile.defaultVehicleType.label,
              profilePeriod:
                  '${profile.workPeriodStart} às ${profile.workPeriodEnd}',
              overtimeRuleLabel: profile.overtimeRuleLabel,
              onStartShift: _startShift,
              onAddManual: _addManualShift,
            )
          : _ActiveShiftView(
              shift: active,
              onMarkArrival: () => _markArrival(active),
              onMarkDeparture: (stop) => _markDeparture(active, stop),
              onSwitchVehicle: (stop) => _switchVehicleAtStop(active, stop: stop),
              onEditShift: () => _editShift(active),
              onFinishShift: () => _finishShift(active),
              appState: widget.appState,
            ),
    );
  }
}

class _IdleShiftView extends StatelessWidget {
  const _IdleShiftView({
    required this.driverName,
    required this.defaultVehicleLabel,
    required this.profilePeriod,
    required this.overtimeRuleLabel,
    required this.onStartShift,
    required this.onAddManual,
  });

  final String driverName;
  final String defaultVehicleLabel;
  final String profilePeriod;
  final String overtimeRuleLabel;
  final VoidCallback onStartShift;
  final VoidCallback onAddManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final greeting =
        driverName.isNotEmpty ? 'Olá, $driverName! Pronto para rodar?' : 'Pronto para rodar?';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          elevation: 0,
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.local_shipping_rounded,
                  size: 40,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(height: 12),
                Text(
                  greeting,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Veículo padrão: $defaultVehicleLabel\n'
                  'Turno: $profilePeriod • Hora extra $overtimeRuleLabel.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onStartShift,
                  icon: const Icon(Icons.play_arrow_rounded, size: 34),
                  label: const Text('Iniciar jornada agora'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(84),
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onAddManual,
          icon: const Icon(Icons.edit_calendar_outlined, size: 26),
          label: const Text('Lançar dia manualmente'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(68),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActiveShiftView extends StatelessWidget {
  const _ActiveShiftView({
    required this.shift,
    required this.appState,
    required this.onMarkArrival,
    required this.onMarkDeparture,
    required this.onSwitchVehicle,
    required this.onEditShift,
    required this.onFinishShift,
  });

  final WorkShift shift;
  final AppState appState;
  final VoidCallback onMarkArrival;
  final ValueChanged<RouteStop> onMarkDeparture;
  final ValueChanged<RouteStop?> onSwitchVehicle;
  final VoidCallback onEditShift;
  final VoidCallback onFinishShift;

  String _formatLiveDuration(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours.toString().padLeft(2, '0');
    final minutes = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();
    final summary = ShiftCalculator.calculateShift(
      shift,
      appState.profile,
      now: now,
    );
    final ongoingStop = shift.ongoingStop;
    final currentVehicle = shift.currentVehicleType;
    final currentPlate = shift.currentVehiclePlate;
    final vehicleLabel = currentPlate.isNotEmpty
        ? '${currentVehicle.label} • $currentPlate'
        : currentVehicle.label;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Card(
          elevation: 0,
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'EM ANDAMENTO',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Início: ${AppFormatters.time(shift.startTime)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  _formatLiveDuration(summary.workedDuration),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'Tempo trabalhado (continua contando mesmo se fechar o app)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _MetricChip(
                      label: 'Veículo atual',
                      value: vehicleLabel,
                    ),
                    _MetricChip(
                      label: 'Paradas',
                      value: '${summary.stopsCount}',
                    ),
                    _MetricChip(
                      label: 'Hora extra',
                      value: AppFormatters.duration(summary.overtimeDuration),
                    ),
                    if (shift.kmInicialMotoEmAberto != null)
                      _MetricChip(
                        label: 'KM inicial (moto)',
                        value: AppFormatters.km(shift.kmInicialMotoEmAberto!),
                      ),
                    if (summary.distanceKm > 0)
                      _MetricChip(
                        label: 'KM moto parcial',
                        value: AppFormatters.km(summary.distanceKm),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (ongoingStop != null)
          Card(
            elevation: 0,
            color: colors.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        color: colors.onTertiaryContainer,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Na empresa: ${ongoingStop.reason}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colors.onTertiaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Chegada às ${AppFormatters.time(ongoingStop.startTime)} '
                              '(${AppFormatters.duration(ongoingStop.durationAt(now))})',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onTertiaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => onMarkDeparture(ongoingStop),
                    icon: const Icon(Icons.logout_rounded, size: 30),
                    label: const Text('Marcar saída'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(80),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => onSwitchVehicle(ongoingStop),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 26),
                    label: const Text('Trocar veículo'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          FilledButton.icon(
            onPressed: onMarkArrival,
            icon: const Icon(Icons.add_location_alt_outlined, size: 32),
            label: const Text('Marcar chegada em empresa'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(88),
              textStyle: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => onSwitchVehicle(null),
            icon: const Icon(Icons.swap_horiz_rounded, size: 26),
            label: const Text('Trocar veículo (Moto / Carro)'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
              textStyle: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        FilledButton.tonalIcon(
          onPressed: onFinishShift,
          icon: const Icon(Icons.stop_circle_outlined, size: 28),
          label: const Text('Encerrar dia'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(72),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onEditShift,
          icon: const Icon(Icons.edit_outlined, size: 24),
          label: const Text('Editar dados'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(64),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Empresas e paradas do dia (${shift.stops.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (shift.stops.isEmpty)
          Text(
            'Nenhuma chegada registrada hoje.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          )
        else
          ...shift.stops.map((stop) {
            final statusText = stop.endTime != null
                ? 'Chegada ${AppFormatters.time(stop.startTime)} • Saída ${AppFormatters.time(stop.endTime!)}'
                : 'Chegada ${AppFormatters.time(stop.startTime)} • no local';
            final switchText = stop.switchedToVehicleType != null
                ? '\nTroca p/ ${stop.switchedToVehicleType!.label}'
                    '${(stop.switchedToVehiclePlate ?? '').isNotEmpty ? ' (${stop.switchedToVehiclePlate})' : ''}'
                : '';
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: ListTile(
                leading: Icon(
                  stop.isOngoing
                      ? Icons.location_on_rounded
                      : Icons.business_outlined,
                ),
                title: Text(
                  stop.reason,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('$statusText$switchText'),
                trailing: Text(
                  AppFormatters.duration(stop.durationAt(now)),
                  style: theme.textTheme.labelLarge,
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
