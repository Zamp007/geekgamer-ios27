import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// Touchpad Configuration Suite (`/touchpad/EditConfigPage`) reconstructed from
/// `package:gamepad_touchpad/` with authentic `ZJ-GP05_PS`, `ZJ-GP05_NS`,
/// `common_PS`, and `common_NS` SVG layouts.
class TouchpadConfigPage extends StatelessWidget {
  final AppStore store;

  const TouchpadConfigPage({super.key, required this.store});

  static const _layouts = {
    'ZJ-GP05 (PS)': 'assets/images/touchpad_svg/ZJ-GP05_PS.svg',
    'ZJ-GP05 (Switch)': 'assets/images/touchpad_svg/ZJ-GP05_NS.svg',
    'Padrão (PS)': 'assets/images/touchpad_svg/common_PS.svg',
    'Padrão (Switch)': 'assets/images/touchpad_svg/common_NS.svg',
  };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final tp = store.touchpadConfig;
        return Scaffold(
          appBar: AppBar(title: const Text('Touchpad do Controle (ZJ-GP05 / PS / NS)')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 170,
                        child: SvgPicture.asset(
                          tp.layoutAsset,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _layouts.entries.map((entry) {
                          return ChoiceChip(
                            label: Text(entry.key),
                            selected: tp.layoutAsset == entry.value,
                            onSelected: (_) => store.updateTouchpad(
                                tp.copyWith(layoutAsset: entry.value)),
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
                        title: const Text('Ativar Touchpad'),
                        value: tp.enabled,
                        onChanged: (v) =>
                            store.updateTouchpad(tp.copyWith(enabled: v)),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Toque para Clicar (Tap-to-Click)'),
                        value: tp.tapToClick,
                        onChanged: (v) =>
                            store.updateTouchpad(tp.copyWith(tapToClick: v)),
                      ),
                      const SizedBox(height: 6),
                      const Text('Modo do Touchpad',
                          style: TextStyle(fontSize: 12, color: Colors.white70)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Mouse / Ponteiro'),
                            selected: tp.mode == 'mouse',
                            onSelected: (_) =>
                                store.updateTouchpad(tp.copyWith(mode: 'mouse')),
                          ),
                          ChoiceChip(
                            label: const Text('Analógico'),
                            selected: tp.mode == 'stick',
                            onSelected: (_) =>
                                store.updateTouchpad(tp.copyWith(mode: 'stick')),
                          ),
                          ChoiceChip(
                            label: const Text('Botões Divididos'),
                            selected: tp.mode == 'splitButtons',
                            onSelected: (_) => store.updateTouchpad(
                                tp.copyWith(mode: 'splitButtons')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const SizedBox(width: 130, child: Text('Sensibilidade X')),
                          Expanded(
                            child: Slider(
                              value: tp.sensitivityX,
                              min: 0.3,
                              max: 4.0,
                              onChanged: (v) => store
                                  .updateTouchpad(tp.copyWith(sensitivityX: v)),
                            ),
                          ),
                          Text(tp.sensitivityX.toStringAsFixed(2),
                              style: const TextStyle(color: AppTheme.accentCyan)),
                        ],
                      ),
                      Row(
                        children: [
                          const SizedBox(width: 130, child: Text('Sensibilidade Y')),
                          Expanded(
                            child: Slider(
                              value: tp.sensitivityY,
                              min: 0.3,
                              max: 4.0,
                              onChanged: (v) => store
                                  .updateTouchpad(tp.copyWith(sensitivityY: v)),
                            ),
                          ),
                          Text(tp.sensitivityY.toStringAsFixed(2),
                              style: const TextStyle(color: AppTheme.accentCyan)),
                        ],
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
