import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/models/mapping_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// Hitbox Arcade Suite (`/hitbox_edit_config`, `/hitboxTournamentLock`)
/// reconstructed from `package:gamepad/hitbox/` & `package:geekgamer/ugui/hitbox_font_uploader.dart`.
class HitboxConfigPage extends StatelessWidget {
  final AppStore store;

  const HitboxConfigPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final hb = store.hitboxConfig;
        return Scaffold(
          appBar: AppBar(title: const Text('HY_HITBOX — Arcade & Torneio')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 165,
                        child: SvgPicture.asset(
                          'assets/images/roc/HY_HITBOX.svg',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Layout All-Button HY_HITBOX / v3',
                        style: TextStyle(fontWeight: FontWeight.w700),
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
                      const Text('Limpeza SOCD (Simultaneous Opposing Cardinal Directions)',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Neutro (CPT Standard)'),
                            selected: hb.socdMode == SocdMode.neutral,
                            onSelected: (_) => store.updateHitbox(
                                hb.copyWith(socdMode: SocdMode.neutral)),
                          ),
                          ChoiceChip(
                            label: const Text('Prioridade Cima (Up)'),
                            selected: hb.socdMode == SocdMode.upPriority,
                            onSelected: (_) => store.updateHitbox(
                                hb.copyWith(socdMode: SocdMode.upPriority)),
                          ),
                          ChoiceChip(
                            label: const Text('Última Entrada (Last Win)'),
                            selected: hb.socdMode == SocdMode.lastInputPriority,
                            onSelected: (_) => store.updateHitbox(hb.copyWith(
                                socdMode: SocdMode.lastInputPriority)),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Trava de Torneio (Tournament Lock)'),
                        subtitle: Text(
                            'Bloqueia botões de sistema: ${hb.lockedSystemButtons.join(", ")}'),
                        value: hb.tournamentLockEnabled,
                        onChanged: (v) => store.updateHitbox(
                            hb.copyWith(tournamentLockEnabled: v)),
                      ),
                      Row(
                        children: [
                          const SizedBox(width: 140, child: Text('Debounce (ms)')),
                          Expanded(
                            child: Slider(
                              value: hb.debounceMs.toDouble(),
                              min: 0,
                              max: 15,
                              divisions: 15,
                              onChanged: (v) => store.updateHitbox(
                                  hb.copyWith(debounceMs: v.round())),
                            ),
                          ),
                          Text('${hb.debounceMs} ms',
                              style: const TextStyle(color: AppTheme.accentCyan)),
                        ],
                      ),
                      const Divider(height: 24),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.font_download_outlined,
                            color: AppTheme.accentAmber),
                        title: const Text('Upload de Fonte OLED (UGUI)'),
                        subtitle: Text('Fonte atual: ${hb.oledFontName}'),
                        trailing: FilledButton.tonal(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Pacote de fonte OPPOSans20-ExtraLight enviado ao display OLED.'),
                              ),
                            );
                          },
                          child: const Text('Enviar'),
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
