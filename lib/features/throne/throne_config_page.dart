import 'package:flutter/material.dart';
import '../../core/models/mapping_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// Interactive Throne & iPega PG-9116 Keyboard/Mouse Mapping Canvas (`/throneConfig`).
/// Supports drag-and-drop positioning, live iOS 27 `GCKeyboard`/`GCMouse` key capture,
/// node attribute editing, macro binding, share code export, and direct BLE upload.
class ThroneConfigPage extends StatefulWidget {
  final AppStore store;

  const ThroneConfigPage({super.key, required this.store});

  @override
  State<ThroneConfigPage> createState() => _ThroneConfigPageState();
}

class _ThroneConfigPageState extends State<ThroneConfigPage> {
  late List<KeyNode> _nodes;
  String? _selectedNodeId;
  bool _capturingKey = false;

  @override
  void initState() {
    super.initState();
    _nodes = List<KeyNode>.from(widget.store.activeConfig.keyNodes);
  }

  KeyNode? get _selectedNode {
    if (_selectedNodeId == null) return null;
    for (final n in _nodes) {
      if (n.id == _selectedNodeId) return n;
    }
    return null;
  }

  void _addNewNode(KeyNodeType type) {
    final id = 'key_${DateTime.now().millisecondsSinceEpoch}';
    final label = switch (type) {
      KeyNodeType.rockerWasd => 'WASD',
      KeyNodeType.mouseAimView => 'AIM',
      KeyNodeType.fireClick => 'FIRE',
      KeyNodeType.cursorToggle => 'CURSOR',
      KeyNodeType.macro => 'MACRO',
      KeyNodeType.rapidFire => 'TURBO',
      _ => 'KEY',
    };
    setState(() {
      _nodes.add(KeyNode(
        id: id,
        label: label,
        hidUsageCode: 0x04,
        x: 0.5,
        y: 0.5,
        radius: type == KeyNodeType.rockerWasd ? 44 : 26,
        type: type,
      ));
      _selectedNodeId = id;
    });
  }

  void _updateNode(KeyNode updated) {
    final idx = _nodes.indexWhere((n) => n.id == updated.id);
    if (idx >= 0) {
      setState(() => _nodes[idx] = updated);
    }
  }

  void _deleteSelected() {
    if (_selectedNodeId == null) return;
    setState(() {
      _nodes.removeWhere((n) => n.id == _selectedNodeId);
      _selectedNodeId = null;
    });
  }

  void _startLiveKeyCapture() {
    final node = _selectedNode;
    if (node == null) return;
    setState(() => _capturingKey = true);
    widget.store.inputService.onCaptureNextInput = (label, hidCode, source) {
      if (!mounted) return;
      _updateNode(node.copyWith(label: label, hidUsageCode: hidCode));
      setState(() => _capturingKey = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tecla capturada via iOS 27 ($source): $label (HID 0x${hidCode.toRadixString(16)})'),
          duration: const Duration(seconds: 2),
        ),
      );
    };
  }

  Future<void> _saveAndSync() async {
    final updated = widget.store.activeConfig.copyWith(
      keyNodes: _nodes,
      targetDeviceModel:
          widget.store.bleManager.connectedDevice?.profile.modelCode ?? 'PG-9116',
    );
    await widget.store.saveConfig(updated, syncToHardware: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Mapeamento salvo e enviado para ${widget.store.bleManager.connectedDevice?.name ?? "dispositivo"} (${_nodes.length} teclas)!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.store.activeConfig;
    return Scaffold(
      appBar: AppBar(
        title: Text('Editor Throne KBM — ${cfg.name}',
            style: const TextStyle(fontSize: 15)),
        actions: [
          IconButton(
            tooltip: 'Smart Recoil',
            icon: const Icon(Icons.gps_fixed),
            onPressed: () => Navigator.pushNamed(context, '/thronePressGun'),
          ),
          IconButton(
            tooltip: 'Parâmetros Mouse/Teclado',
            icon: const Icon(Icons.mouse),
            onPressed: () => Navigator.pushNamed(context, '/keyboardParam'),
          ),
          IconButton(
            tooltip: 'Testar Entrada Live',
            icon: const Icon(Icons.play_arrow),
            onPressed: () => Navigator.pushNamed(context, '/testPage'),
          ),
          FilledButton.icon(
            onPressed: _saveAndSync,
            icon: const Icon(Icons.save, size: 16),
            label: const Text('Salvar & Sync'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Top toolbar for adding nodes
          Container(
            color: AppTheme.surfaceDark,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _toolBtn('Tecla Normal', Icons.add_circle_outline,
                      () => _addNewNode(KeyNodeType.normal)),
                  _toolBtn('WASD', Icons.gamepad_outlined,
                      () => _addNewNode(KeyNodeType.rockerWasd)),
                  _toolBtn('Mira Mouse', Icons.my_location,
                      () => _addNewNode(KeyNodeType.mouseAimView)),
                  _toolBtn('Disparo', Icons.flash_on,
                      () => _addNewNode(KeyNodeType.fireClick)),
                  _toolBtn('Cursor', Icons.near_me,
                      () => _addNewNode(KeyNodeType.cursorToggle)),
                  _toolBtn('Turbo', Icons.repeat,
                      () => _addNewNode(KeyNodeType.rapidFire)),
                  _toolBtn('Macro', Icons.bolt,
                      () => _addNewNode(KeyNodeType.macro)),
                  if (_selectedNode != null) ...[
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: _deleteSelected,
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.accentRed, size: 16),
                      label: const Text('Remover',
                          style: TextStyle(color: AppTheme.accentRed)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Interactive Mapping Canvas
          Expanded(
            flex: 3,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/mappingModeBG.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: AppTheme.bgDark),
                    ),
                    Container(color: Colors.black.withValues(alpha: 0.45)),
                    ..._nodes.map((node) {
                      final cx = node.x * constraints.maxWidth;
                      final cy = node.y * constraints.maxHeight;
                      final isSelected = node.id == _selectedNodeId;
                      return Positioned(
                        left: cx - node.radius,
                        top: cy - node.radius,
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedNodeId = node.id),
                          onPanUpdate: (details) {
                            final nx = ((cx + details.delta.dx) /
                                    constraints.maxWidth)
                                .clamp(0.03, 0.97);
                            final ny = ((cy + details.delta.dy) /
                                    constraints.maxHeight)
                                .clamp(0.05, 0.95);
                            _updateNode(node.copyWith(x: nx, y: ny));
                          },
                          child: Container(
                            width: node.radius * 2,
                            height: node.radius * 2,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _colorForType(node.type)
                                  .withValues(alpha: isSelected ? 0.55 : 0.32),
                              border: Border.all(
                                color: isSelected
                                    ? Colors.white
                                    : _colorForType(node.type),
                                width: isSelected ? 2.5 : 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                node.label,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
          // Bottom Attribute Inspector Panel
          if (_selectedNode != null) _buildAttributeInspector(_selectedNode!),
        ],
      ),
    );
  }

  Widget _buildAttributeInspector(KeyNode node) {
    return Container(
      color: AppTheme.surfaceDark,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Atributos da Tecla: ${node.label} (${node.type.name})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: _startLiveKeyCapture,
                icon: Icon(
                  _capturingKey ? Icons.hearing : Icons.keyboard,
                  size: 16,
                ),
                label: Text(_capturingKey
                    ? 'Pressione tecla/mouse agora...'
                    : 'Capturar Tecla/Mouse (iOS 27)'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 190,
                child: Row(
                  children: [
                    const Text('Raio:', style: TextStyle(fontSize: 12)),
                    Expanded(
                      child: Slider(
                        value: node.radius,
                        min: 18,
                        max: 64,
                        onChanged: (v) => _updateNode(node.copyWith(radius: v)),
                      ),
                    ),
                  ],
                ),
              ),
              if (node.type == KeyNodeType.rapidFire)
                SizedBox(
                  width: 210,
                  child: Row(
                    children: [
                      Text('Turbo ${node.turboFrequencyHz}Hz',
                          style: const TextStyle(fontSize: 12)),
                      Expanded(
                        child: Slider(
                          value: node.turboFrequencyHz.toDouble(),
                          min: 2,
                          max: 40,
                          onChanged: (v) => _updateNode(
                              node.copyWith(turboFrequencyHz: v.round())),
                        ),
                      ),
                    ],
                  ),
                ),
              if (node.type == KeyNodeType.mouseAimView)
                SizedBox(
                  width: 220,
                  child: Row(
                    children: [
                      Text('Sens X: ${node.sensitivityX.toStringAsFixed(1)}',
                          style: const TextStyle(fontSize: 12)),
                      Expanded(
                        child: Slider(
                          value: node.sensitivityX,
                          min: 0.2,
                          max: 5.0,
                          onChanged: (v) => _updateNode(
                            node.copyWith(sensitivityX: v, sensitivityY: v),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              FilterChip(
                label: const Text('Pausar Hip-Fire'),
                selected: node.hipFirePause,
                onSelected: (v) => _updateNode(node.copyWith(hipFirePause: v)),
              ),
              FilterChip(
                label: const Text('Alternar Cursor ao Clicar'),
                selected: node.toggleCursorOnClick,
                onSelected: (v) =>
                    _updateNode(node.copyWith(toggleCursorOnClick: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(String label, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: Icon(icon, size: 16, color: AppTheme.accentCyan),
        label: Text(label),
        onPressed: onTap,
      ),
    );
  }

  Color _colorForType(KeyNodeType type) {
    switch (type) {
      case KeyNodeType.rockerWasd:
        return AppTheme.accentBlue;
      case KeyNodeType.mouseAimView:
        return AppTheme.accentCyan;
      case KeyNodeType.fireClick:
        return AppTheme.accentRed;
      case KeyNodeType.cursorToggle:
        return AppTheme.accentGreen;
      case KeyNodeType.macro:
        return Colors.purpleAccent;
      case KeyNodeType.rapidFire:
        return AppTheme.accentAmber;
      default:
        return Colors.blueGrey;
    }
  }
}
