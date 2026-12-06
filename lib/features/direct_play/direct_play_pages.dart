import 'package:flutter/material.dart';
import '../../core/models/device_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/curve_painter.dart';

/// Direct Play Config & iOS Direct Guide (`/gamepedConfig`, `/directAdFun`)
/// reconstructed from `package:gameped_direct/`.
class DirectPlayConfigPage extends StatelessWidget {
  final AppStore store;

  const DirectPlayConfigPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final dev = store.bleManager.connectedDevice;
        return Scaffold(
          appBar: AppBar(
            title: const Text('iOS Direct Play — Mapeamento Direto'),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/testPage'),
                icon: const Icon(Icons.play_circle_outline),
                label: const Text('Testar'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Modo Direct Play no iOS 27 + iPega PG-9116',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentCyan),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'No iOS 27, o Geekgamer utiliza reconhecimento nativo GCKeyboard/GCMouse combinado com a fila BLE de baixa latência para enviar toques diretos e manter compatibilidade com dispositivos iPega PG-9116 e série ZJ.',
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () {
                              store.switchOperatingMode(
                                  DeviceOperatingMode.iosDirectPlay);
                            },
                            icon: const Icon(Icons.touch_app, size: 16),
                            label: const Text('Ativar Modo iOS Direct'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/throneConfig'),
                            icon: const Icon(Icons.edit, size: 16),
                            label: const Text('Abrir Editor de Teclas'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/TutorialPage'),
                            icon: const Icon(Icons.help_outline, size: 16),
                            label: const Text('Guia Passo a Passo iOS'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.bluetooth_connected,
                          color: AppTheme.accentGreen),
                      title: Text('Dispositivo Ativo: ${dev?.name ?? "Nenhum"}'),
                      subtitle: Text(
                          'Protocolo: ${dev?.profile.bleProfiles.first.protocolFamily ?? "N/A"} • Modo: ${dev?.activeMode.name ?? "N/A"}'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.bolt, color: Colors.purpleAccent),
                      title: const Text('Macros e Combos Direct Play'),
                      subtitle: Text(
                          '${store.activeConfig.macros.length} macros e ${store.activeConfig.comboKeys.length} combos configurados'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(context, '/macroEdit'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.verified_user_outlined,
                          color: AppTheme.accentAmber),
                      title: const Text('Ativação com Fio / Sem Fio'),
                      subtitle: const Text(
                          'Verifique permissões Bluetooth, Zoom e AssistiveTouch.'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(context, '/wiredAct'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text('Guia Visual de Calibração iOS',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SizedBox(
                height: 170,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _guideStepCard('Passo 1', 'assets/images/ios_guide/ios_guide_step01.png'),
                    _guideStepCard('Passo 2', 'assets/images/ios_guide/ios_guide_step02.png'),
                    _guideStepCard('Passo 3', 'assets/images/ios_guide/ios_guide_step03.png'),
                    _guideStepCard('Passo 4', 'assets/images/ios_guide/ios_guide_step04.png'),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _guideStepCard(String title, String assetPath) {
    return Container(
      width: 210,
      margin: const EdgeInsets.only(right: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Image.asset(
                assetPath,
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.image_not_supported_outlined)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Real-Time Input & Touch Verification Suite (`/testPage` & `/twoTestPage`)
/// Tests iOS 27 Mouse, Keyboard, Gamepad sticks, Crosshair touch, and BLE GATT log.
class LiveInputTestPage extends StatefulWidget {
  final AppStore store;

  const LiveInputTestPage({super.key, required this.store});

  @override
  State<LiveInputTestPage> createState() => _LiveInputTestPageState();
}

class _LiveInputTestPageState extends State<LiveInputTestPage> {
  Offset _touchPoint = const Offset(180, 120);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final input = widget.store.inputService;
        final ble = widget.store.bleManager;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Teste em Tempo Real (iOS 27 KBM + Controle + BLE)'),
            actions: [
              FilledButton.tonalIcon(
                onPressed: () => input.setPointerLock(!input.pointerLocked),
                icon: Icon(
                    input.pointerLocked ? Icons.lock : Icons.lock_open,
                    size: 16),
                label: Text(
                    input.pointerLocked ? 'Destravar Mouse' : 'Pointer Lock'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Row(
            children: [
              // Left: Interactive Crosshair + Simulated Mouse/Key buttons
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onPanUpdate: (d) =>
                            setState(() => _touchPoint = d.localPosition),
                        onTapDown: (d) =>
                            setState(() => _touchPoint = d.localPosition),
                        child: Container(
                          margin: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceDark,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: CustomPaint(
                              painter: CrossLinePainter(point: _touchPoint),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'X: ${_touchPoint.dx.toStringAsFixed(0)}  Y: ${_touchPoint.dy.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                          color: AppTheme.accentCyan,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Mouse Delta iOS 27: dX=${input.lastMouseDeltaX.toStringAsFixed(1)}, dY=${input.lastMouseDeltaY.toStringAsFixed(1)}',
                                      style: const TextStyle(
                                          fontSize: 12, color: Colors.white70),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'L-Stick (${input.leftStickX.toStringAsFixed(2)}, ${input.leftStickY.toStringAsFixed(2)})  |  R-Stick (${input.rightStickX.toStringAsFixed(2)}, ${input.rightStickY.toStringAsFixed(2)})',
                                      style: const TextStyle(
                                          fontSize: 11, color: Colors.white60),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ...input.pressedKeys.map((k) => Chip(
                              label: Text('KB: $k'),
                              backgroundColor:
                                  AppTheme.accentCyan.withValues(alpha: 0.25))),
                          ...input.pressedMouseButtons.map((m) => Chip(
                              label: Text(m),
                              backgroundColor:
                                  AppTheme.accentGreen.withValues(alpha: 0.25))),
                          ...input.pressedGamepadButtons.map((g) => Chip(
                              label: Text('PAD: $g'),
                              backgroundColor:
                                  AppTheme.accentAmber.withValues(alpha: 0.25))),
                          if (input.pressedKeys.isEmpty &&
                              input.pressedMouseButtons.isEmpty &&
                              input.pressedGamepadButtons.isEmpty)
                            const Text(
                              'Pressione teclas no teclado, mova/clique no mouse ou use o controle...',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.white54),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Right: Live Event & BLE Packet Log
              Expanded(
                flex: 2,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Log de Eventos & Pacotes BLE',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accentCyan,
                              fontSize: 12)),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView(
                          children: [
                            ...input.recentEvents.take(15).map((e) => Text(
                                  '[${e.source.toUpperCase()}] ${e.type}: ${e.label}',
                                  style: const TextStyle(
                                      fontSize: 11, fontFamily: 'monospace'),
                                )),
                            const Divider(),
                            ...ble.packetLog.take(20).map((line) => Text(
                                  line,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white60,
                                      fontFamily: 'monospace'),
                                )),
                          ],
                        ),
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
