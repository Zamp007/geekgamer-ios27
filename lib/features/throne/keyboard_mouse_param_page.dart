import 'package:flutter/material.dart';
import '../../core/models/mapping_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// iOS 27 Mouse & Keyboard Parameters (`/keyboardParam`) reconstructed from
/// `package:geekgamer/ui/keyboard_param/` + native iOS 27 `GCMouse`/`GCKeyboard` controls.
class KeyboardMouseParamPage extends StatelessWidget {
  final AppStore store;

  const KeyboardMouseParamPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final p = store.kbmParams;
        final input = store.inputService;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Mouse & Teclado — Motor Nativo iOS 27'),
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
                        'Reconhecimento Nativo iOS 27 (GCMouse / GCKeyboard / Pointer Lock)',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentCyan),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Usar Raw Delta do Mouse (iOS 27 GCMouse)'),
                        subtitle: const Text(
                            'Lê deslocamento bruto sem aceleração do sistema para mira 1:1 em jogos FPS.'),
                        value: p.ios27RawMouseDelta,
                        onChanged: (v) => store
                            .updateKbmParams(p.copyWith(ios27RawMouseDelta: v)),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Ativar Pointer Lock (prefersPointerLocked)'),
                        subtitle: const Text(
                            'Bloqueia o ponteiro do mouse na tela durante o jogo/teste.'),
                        value: input.pointerLocked,
                        onChanged: (v) async {
                          await input.setPointerLock(v);
                          await store.updateKbmParams(
                              p.copyWith(pointerLockInGame: v));
                        },
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Delta Mouse Live: dX=${input.lastMouseDeltaX.toStringAsFixed(1)} | dY=${input.lastMouseDeltaY.toStringAsFixed(1)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () => input.rescanPeripherals(),
                            child: const Text('Detectar Periféricos'),
                          ),
                        ],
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
                      const Text('DPI & Taxa de Polling (iPega PG-9116 / ZJ-MB05)',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [800, 1200, 1600, 2400, 3200, 4800].map((dpi) {
                          return ChoiceChip(
                            label: Text('$dpi DPI'),
                            selected: p.mouseDpi == dpi,
                            onSelected: (_) =>
                                store.updateKbmParams(p.copyWith(mouseDpi: dpi)),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      const Text('Taxa de Polling USB/BLE (Hz)',
                          style: TextStyle(fontSize: 12, color: Colors.white70)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [125, 250, 500, 1000].map((hz) {
                          return ChoiceChip(
                            label: Text('${hz}Hz'),
                            selected: p.pollingRateHz == hz,
                            onSelected: (_) => store
                                .updateKbmParams(p.copyWith(pollingRateHz: hz)),
                          );
                        }).toList(),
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
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Bloquear Eixos X/Y (Sincronizar)'),
                        value: p.lockXY,
                        onChanged: (v) =>
                            store.updateKbmParams(p.copyWith(lockXY: v)),
                      ),
                      _sensSlider(
                        'Sensibilidade Câmera X',
                        p.mouseSensitivityX,
                        (v) => store.updateKbmParams(p.copyWith(
                          mouseSensitivityX: v,
                          mouseSensitivityY: p.lockXY ? v : p.mouseSensitivityY,
                        )),
                      ),
                      _sensSlider(
                        'Sensibilidade Câmera Y',
                        p.mouseSensitivityY,
                        (v) => store.updateKbmParams(p.copyWith(
                          mouseSensitivityY: v,
                          mouseSensitivityX: p.lockXY ? v : p.mouseSensitivityX,
                        )),
                      ),
                      _sensSlider(
                        'Sensibilidade Mira (ADS) X',
                        p.adsSensitivityX,
                        (v) => store.updateKbmParams(p.copyWith(
                          adsSensitivityX: v,
                          adsSensitivityY: p.lockXY ? v : p.adsSensitivityY,
                        )),
                      ),
                      _sensSlider(
                        'Sensibilidade Mira (ADS) Y',
                        p.adsSensitivityY,
                        (v) => store.updateKbmParams(p.copyWith(
                          adsSensitivityY: v,
                          adsSensitivityX: p.lockXY ? v : p.adsSensitivityX,
                        )),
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
                      const Text('Estilo do Cursor Virtual',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: MouseCursorStyle.values.map((style) {
                          return ChoiceChip(
                            label: Text(style.name),
                            selected: p.cursorStyle == style,
                            onSelected: (_) => store
                                .updateKbmParams(p.copyWith(cursorStyle: style)),
                          );
                        }).toList(),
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

  Widget _sensSlider(String label, double value, ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(width: 175, child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: value.clamp(0.2, 5.0),
            min: 0.2,
            max: 5.0,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 42,
          child: Text(value.toStringAsFixed(2), textAlign: TextAlign.right),
        ),
      ],
    );
  }
}
