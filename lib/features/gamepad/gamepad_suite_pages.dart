import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/mapping_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/curve_painter.dart';

/// Complete Gamepad Tuning Suite (`/EditConfigPage`) covering all tabs from `package:gamepad`:
/// Rocker Deadzone & Bezier Curve, Triggers L2/R2, Vibration Motors, Gyroscope/Motion, Combos.
class GamepadConfigSuitePage extends StatefulWidget {
  final AppStore store;

  const GamepadConfigSuitePage({super.key, required this.store});

  @override
  State<GamepadConfigSuitePage> createState() => _GamepadConfigSuitePageState();
}

class _GamepadConfigSuitePageState extends State<GamepadConfigSuitePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _editingLeftStick = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Configurações Avançadas do Controle'),
            bottom: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: const [
                Tab(icon: Icon(Icons.show_chart), text: 'Analógicos & Curva'),
                Tab(icon: Icon(Icons.linear_scale), text: 'Gatilhos L2/R2'),
                Tab(icon: Icon(Icons.vibration), text: 'Vibração'),
                Tab(icon: Icon(Icons.screen_rotation), text: 'Giroscópio'),
                Tab(icon: Icon(Icons.join_inner), text: 'Combos'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabs,
            children: [
              _buildRockerTab(),
              _buildTriggerTab(),
              _buildVibrationTab(),
              _buildGyroTab(),
              _buildComboTab(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRockerTab() {
    final curve =
        _editingLeftStick ? widget.store.leftRocker : widget.store.rightRocker;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Analógico Esquerdo (L3)')),
            ButtonSegment(value: false, label: Text('Analógico Direito (R3)')),
          ],
          selected: {_editingLeftStick},
          onSelectionChanged: (s) => setState(() => _editingLeftStick = s.first),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: CustomPaint(painter: ResponseCurvePainter(curve: curve)),
                ),
                const SizedBox(height: 12),
                _slider(
                  'Zona Morta Interna (%)',
                  curve.innerDeadzone.toDouble(),
                  0,
                  35,
                  (v) => widget.store.updateRocker(
                    _editingLeftStick,
                    curve.copyWith(innerDeadzone: v.round()),
                  ),
                ),
                _slider(
                  'Limite Externo (%)',
                  curve.outerDeadzone.toDouble(),
                  60,
                  100,
                  (v) => widget.store.updateRocker(
                    _editingLeftStick,
                    curve.copyWith(outerDeadzone: v.round()),
                  ),
                ),
                _slider(
                  'Curva Ponto 1 (Y)',
                  curve.curvePoint1Y,
                  0.05,
                  0.95,
                  (v) => widget.store.updateRocker(
                    _editingLeftStick,
                    curve.copyWith(curvePoint1Y: v),
                  ),
                  decimal: true,
                ),
                _slider(
                  'Curva Ponto 2 (Y)',
                  curve.curvePoint2Y,
                  0.05,
                  0.98,
                  (v) => widget.store.updateRocker(
                    _editingLeftStick,
                    curve.copyWith(curvePoint2Y: v),
                  ),
                  decimal: true,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Inverter Eixo Y'),
                  value: curve.invertY,
                  onChanged: (v) => widget.store.updateRocker(
                    _editingLeftStick,
                    curve.copyWith(invertY: v),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => widget.store.updateRocker(
                        _editingLeftStick,
                        curve.copyWith(innerDeadzone: 0),
                      ),
                      child: const Text('Zona Morta Zero'),
                    ),
                    OutlinedButton(
                      onPressed: () => widget.store.updateRocker(
                        _editingLeftStick,
                        const RockerCurveConfig(),
                      ),
                      child: const Text('Curva Padrão'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTriggerTab() {
    final t = widget.store.triggerConfig;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gatilho Esquerdo (LT / L2)',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Modo Hair-Trigger (Disparo Rápido)'),
                  value: t.leftHairTrigger,
                  onChanged: (v) =>
                      widget.store.updateTrigger(t.copyWith(leftHairTrigger: v)),
                ),
                _slider(
                  'Zona Morta Inicial',
                  t.leftStartDeadzone.toDouble(),
                  0,
                  40,
                  (v) => widget.store
                      .updateTrigger(t.copyWith(leftStartDeadzone: v.round())),
                ),
                _slider(
                  'Curso Máximo',
                  t.leftEndLimit.toDouble(),
                  50,
                  100,
                  (v) => widget.store
                      .updateTrigger(t.copyWith(leftEndLimit: v.round())),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gatilho Direito (RT / R2)',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Modo Hair-Trigger (Disparo Rápido)'),
                  value: t.rightHairTrigger,
                  onChanged: (v) => widget.store
                      .updateTrigger(t.copyWith(rightHairTrigger: v)),
                ),
                _slider(
                  'Zona Morta Inicial',
                  t.rightStartDeadzone.toDouble(),
                  0,
                  40,
                  (v) => widget.store
                      .updateTrigger(t.copyWith(rightStartDeadzone: v.round())),
                ),
                _slider(
                  'Curso Máximo',
                  t.rightEndLimit.toDouble(),
                  50,
                  100,
                  (v) => widget.store
                      .updateTrigger(t.copyWith(rightEndLimit: v.round())),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVibrationTab() {
    final vib = widget.store.vibrationConfig;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ativar Vibração (CoreHaptics & Motores BLE)'),
                  value: vib.enabled,
                  onChanged: (v) =>
                      widget.store.updateVibration(vib.copyWith(enabled: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vibração Contínua ao Segurar Gatilho'),
                  value: vib.continuousVibration,
                  onChanged: (v) => widget.store
                      .updateVibration(vib.copyWith(continuousVibration: v)),
                ),
                _slider(
                  'Motor Esquerdo (%)',
                  vib.leftMotorIntensity.toDouble(),
                  0,
                  100,
                  (v) => widget.store.updateVibration(
                      vib.copyWith(leftMotorIntensity: v.round())),
                ),
                _slider(
                  'Motor Direito (%)',
                  vib.rightMotorIntensity.toDouble(),
                  0,
                  100,
                  (v) => widget.store.updateVibration(
                      vib.copyWith(rightMotorIntensity: v.round())),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => widget.store.inputService.triggerHaptic(
                    intensity: ((vib.leftMotorIntensity + vib.rightMotorIntensity) /
                            200.0)
                        .clamp(0.1, 1.0),
                    durationMs: 250,
                  ),
                  icon: const Icon(Icons.vibration),
                  label: const Text('Testar Vibração Agora'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGyroTab() {
    final g = widget.store.gyroConfig;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ativar Controle de Movimento (Giroscópio)'),
                  value: g.enabled,
                  onChanged: (v) =>
                      widget.store.updateGyro(g.copyWith(enabled: v)),
                ),
                const Text('Modo de Saída do Giroscópio',
                    style: TextStyle(fontSize: 12, color: Colors.white70)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Analógico Direito'),
                      selected: g.outputMode == 'rightStick',
                      onSelected: (_) => widget.store
                          .updateGyro(g.copyWith(outputMode: 'rightStick')),
                    ),
                    ChoiceChip(
                      label: const Text('Mouse (iOS 27)'),
                      selected: g.outputMode == 'mouse',
                      onSelected: (_) => widget.store
                          .updateGyro(g.copyWith(outputMode: 'mouse')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _slider(
                  'Sensibilidade X',
                  g.sensitivityX,
                  0.2,
                  5.0,
                  (v) => widget.store.updateGyro(g.copyWith(sensitivityX: v)),
                  decimal: true,
                ),
                _slider(
                  'Sensibilidade Y',
                  g.sensitivityY,
                  0.2,
                  5.0,
                  (v) => widget.store.updateGyro(g.copyWith(sensitivityY: v)),
                  decimal: true,
                ),
                _slider(
                  'Zona Morta Giro',
                  g.deadzone.toDouble(),
                  0,
                  20,
                  (v) =>
                      widget.store.updateGyro(g.copyWith(deadzone: v.round())),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Inverter Eixo X'),
                  value: g.invertX,
                  onChanged: (v) =>
                      widget.store.updateGyro(g.copyWith(invertX: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Inverter Eixo Y'),
                  value: g.invertY,
                  onChanged: (v) =>
                      widget.store.updateGyro(g.copyWith(invertY: v)),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    widget.store
                        .updateGyro(g.copyWith(driftCalibrated: true));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Giroscópio calibrado e drift corrigido!'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.compass_calibration),
                  label: const Text('Calibrar Giroscópio (Corrigir Drift)'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComboTab() {
    final cfg = widget.store.activeConfig;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...cfg.comboKeys.map((c) => Card(
              child: ListTile(
                leading: const Icon(Icons.join_inner, color: AppTheme.accentCyan),
                title: Text('${c.firstKey} + ${c.secondKey} -> ${c.targetLabel}'),
                subtitle: Text('Intervalo: ${c.intervalMs} ms'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppTheme.accentRed),
                  onPressed: () {
                    final list = cfg.comboKeys.where((x) => x.id != c.id).toList();
                    widget.store.saveConfig(cfg.copyWith(comboKeys: list));
                  },
                ),
              ),
            )),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: () {
            final newCombo = ComboKeyBinding(
              id: 'cmb_${DateTime.now().millisecondsSinceEpoch}',
              firstKey: 'LALT',
              secondKey: 'E',
              targetLabel: 'Inclinar + Mirar',
              intervalMs: 25,
            );
            widget.store.saveConfig(
              cfg.copyWith(comboKeys: [...cfg.comboKeys, newCombo]),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Adicionar Tecla Combo'),
        ),
      ],
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    bool decimal = false,
  }) {
    return Row(
      children: [
        SizedBox(width: 155, child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            decimal ? value.toStringAsFixed(2) : value.round().toString(),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

/// Macro Editor (`/macroEdit`) supporting up to 16 macros, step sequencing,
/// start modes (Once / Hold Loop / Toggle Loop), and BLE hardware upload.
class MacroEditorPage extends StatelessWidget {
  final AppStore store;

  const MacroEditorPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final cfg = store.activeConfig;
        return Scaffold(
          appBar: AppBar(
            title: Text('Editor de Macros (${cfg.macros.length}/16)'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...cfg.macros.map((m) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ExpansionTile(
                      leading: const Icon(Icons.bolt, color: Colors.purpleAccent),
                      title: Text(m.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        'Gatilho: ${m.triggerKeyLabel} • Modo: ${m.startMode.name} • ${m.steps.length} passo(s)',
                      ),
                      children: [
                        ...m.steps.asMap().entries.map((e) => ListTile(
                              dense: true,
                              title: Text(
                                'Passo ${e.key + 1}: ${e.value.actionType.toUpperCase()} (${(e.value.x * 100).round()}%, ${(e.value.y * 100).round()}%)',
                              ),
                              subtitle: Text(
                                'Atraso: ${e.value.delayBeforeMs}ms • Duração: ${e.value.durationMs}ms',
                              ),
                            )),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  final updatedSteps = [
                                    ...m.steps,
                                    const MacroStep(
                                      actionType: 'tap',
                                      x: 0.75,
                                      y: 0.65,
                                      delayBeforeMs: 40,
                                      durationMs: 50,
                                    ),
                                  ];
                                  final updatedMacros = cfg.macros
                                      .map((x) => x.id == m.id
                                          ? m.copyWith(steps: updatedSteps)
                                          : x)
                                      .toList();
                                  store.saveConfig(
                                      cfg.copyWith(macros: updatedMacros));
                                },
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('Adicionar Passo'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  final updatedMacros = cfg.macros
                                      .where((x) => x.id != m.id)
                                      .toList();
                                  store.saveConfig(
                                      cfg.copyWith(macros: updatedMacros));
                                },
                                icon: const Icon(Icons.delete_outline,
                                    color: AppTheme.accentRed, size: 16),
                                label: const Text('Excluir',
                                    style:
                                        TextStyle(color: AppTheme.accentRed)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: cfg.macros.length >= 16
                    ? null
                    : () {
                        final newMacro = MacroConfig(
                          id: 'mac_${DateTime.now().millisecondsSinceEpoch}',
                          name: 'Nova Macro #${cfg.macros.length + 1}',
                          triggerKeyLabel: 'G',
                          triggerHidCode: 0x0A,
                          startMode: MacroStartMode.once,
                          steps: const [
                            MacroStep(
                              actionType: 'tap',
                              x: 0.50,
                              y: 0.50,
                              delayBeforeMs: 25,
                              durationMs: 45,
                            ),
                          ],
                        );
                        store.saveConfig(
                          cfg.copyWith(macros: [...cfg.macros, newMacro]),
                        );
                      },
                icon: const Icon(Icons.add),
                label: const Text('Criar Nova Macro'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Onboard Config Slot Manager + Share/Import Codes (`/config_Manager`).
class ConfigManagerPage extends StatefulWidget {
  final AppStore store;

  const ConfigManagerPage({super.key, required this.store});

  @override
  State<ConfigManagerPage> createState() => _ConfigManagerPageState();
}

class _ConfigManagerPageState extends State<ConfigManagerPage> {
  final _importController = TextEditingController();

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final dev = widget.store.bleManager.connectedDevice;
        final maxSlots = dev?.profile.maxOnboardSlots ?? 8;

        return Scaffold(
          appBar: AppBar(title: const Text('Gerenciador Onboard & Compartilhamento')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Slots Onboard (${dev?.profile.displayName ?? "PG-9116"})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(maxSlots, (i) {
                          final slot = i + 1;
                          return ChoiceChip(
                            label: Text('Slot #$slot'),
                            selected: dev?.activeOnboardSlot == slot,
                            onSelected: (_) =>
                                widget.store.switchOnboardSlot(slot),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Configurações Salvas',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...widget.store.configs.map((cfg) => Card(
                    child: ListTile(
                      title: Text(cfg.name),
                      subtitle: Text(
                        'Dispositivo: ${cfg.targetDeviceModel} • ${cfg.keyNodes.length} teclas • Código: ${cfg.shareCode}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Copiar Código de Compartilhamento',
                        icon: const Icon(Icons.share, color: AppTheme.accentCyan),
                        onPressed: () {
                          final payload = cfg.encodeSharePayload();
                          Clipboard.setData(ClipboardData(text: payload));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Código de configuração copiado para a área de transferência!'),
                            ),
                          );
                        },
                      ),
                    ),
                  )),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Importar Configuração por Código',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _importController,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Cole aqui o código exportado do Geekgamer...',
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () async {
                          final ok = await widget.store
                              .importConfigFromPayload(_importController.text);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ok
                                  ? 'Configuração importada com sucesso!'
                                  : 'Código inválido ou corrompido.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.download),
                        label: const Text('Importar Código'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
