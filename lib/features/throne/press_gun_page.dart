import 'package:flutter/material.dart';
import '../../core/models/mapping_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// Smart Recoil / Press Gun (`/thronePressGun`) & Flexible Gun (`/flexGunPage`)
/// reconstructed from `package:throne/press_gun/` & `package:throne/flexible_gun/`.
class PressGunPage extends StatelessWidget {
  final AppStore store;

  const PressGunPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final pg = store.activeConfig.pressGun;
        final kbm = store.kbmParams;
        final activeWeapon = pg.weapons.isNotEmpty
            ? pg.weapons[pg.activeWeaponIndex.clamp(0, pg.weapons.length - 1)]
            : const PressGunWeaponProfile(
                id: 'w0', weaponName: 'Default', switchKey: '1');

        void updateWeapon(PressGunWeaponProfile updatedWeapon) {
          final list = List<PressGunWeaponProfile>.from(pg.weapons);
          final idx = pg.activeWeaponIndex.clamp(0, list.length - 1);
          list[idx] = updatedWeapon;
          store.updatePressGun(pg.copyWith(weapons: list));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Controle Inteligente de Recuo (Press & Flexible Gun)'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Ativar Controle de Recuo (Press Gun)'),
                      subtitle: const Text(
                        'Compensa recuo vertical e horizontal ao disparar no iPega PG-9116 / ZJ-MB05.',
                      ),
                      value: pg.enabled,
                      onChanged: (v) =>
                          store.updatePressGun(pg.copyWith(enabled: v)),
                    ),
                    SwitchListTile(
                      title: const Text('Controle de Recuo Dinâmico'),
                      subtitle: const Text(
                        'Ajusta a amplitude automaticamente conforme postura (Em pé / Agachado / Deitado).',
                      ),
                      value: pg.dynamicRecoilCompensation,
                      onChanged: (v) => store.updatePressGun(
                          pg.copyWith(dynamicRecoilCompensation: v)),
                    ),
                    SwitchListTile(
                      title: const Text('Ativar Apenas Mirando (ADS)'),
                      value: pg.onlyWhenAiming,
                      onChanged: (v) =>
                          store.updatePressGun(pg.copyWith(onlyWhenAiming: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text('Slots de Armas',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < pg.weapons.length; i++)
                    ChoiceChip(
                      label: Text(
                          '[${pg.weapons[i].switchKey}] ${pg.weapons[i].weaponName}'),
                      selected: pg.activeWeaponIndex == i,
                      onSelected: (_) => store
                          .updatePressGun(pg.copyWith(activeWeaponIndex: i)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ajuste Fino — ${activeWeapon.weaponName}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accentCyan)),
                      _sliderRow(
                        'Recuo Em Pé',
                        activeWeapon.standingRecoil.toDouble(),
                        0,
                        100,
                        (v) => updateWeapon(
                            activeWeapon.copyWith(standingRecoil: v.round())),
                      ),
                      _sliderRow(
                        'Recuo Agachado',
                        activeWeapon.crouchRecoil.toDouble(),
                        0,
                        100,
                        (v) => updateWeapon(
                            activeWeapon.copyWith(crouchRecoil: v.round())),
                      ),
                      _sliderRow(
                        'Recuo Deitado',
                        activeWeapon.proneRecoil.toDouble(),
                        0,
                        100,
                        (v) => updateWeapon(
                            activeWeapon.copyWith(proneRecoil: v.round())),
                      ),
                      _sliderRow(
                        'Mira 2x',
                        activeWeapon.scope2xRecoil.toDouble(),
                        0,
                        100,
                        (v) => updateWeapon(
                            activeWeapon.copyWith(scope2xRecoil: v.round())),
                      ),
                      _sliderRow(
                        'Mira 4x',
                        activeWeapon.scope4xRecoil.toDouble(),
                        0,
                        100,
                        (v) => updateWeapon(
                            activeWeapon.copyWith(scope4xRecoil: v.round())),
                      ),
                      _sliderRow(
                        'Desvio Horizontal',
                        activeWeapon.horizontalDrift.toDouble(),
                        -30,
                        30,
                        (v) => updateWeapon(
                            activeWeapon.copyWith(horizontalDrift: v.round())),
                      ),
                      _sliderRow(
                        'Intervalo Disparo (ms)',
                        activeWeapon.fireIntervalMs.toDouble(),
                        30,
                        200,
                        (v) => updateWeapon(
                            activeWeapon.copyWith(fireIntervalMs: v.round())),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Flexible Gun (Ajuste Dinâmico de Mira)'),
                        subtitle: const Text(
                            'Acelera transições rápidas de mira sem perder precisão no micro-ajuste.'),
                        value: kbm.flexibleGunEnabled,
                        onChanged: (v) => store.updateKbmParams(
                            kbm.copyWith(flexibleGunEnabled: v)),
                      ),
                      _sliderRow(
                        'Boost Flexible Gun',
                        kbm.flexibleGunBoost,
                        1.0,
                        3.0,
                        (v) => store.updateKbmParams(
                            kbm.copyWith(flexibleGunBoost: v)),
                        isDecimal: true,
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

  Widget _sliderRow(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    bool isDecimal = false,
  }) {
    return Row(
      children: [
        SizedBox(width: 150, child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            isDecimal ? value.toStringAsFixed(2) : value.round().toString(),
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
