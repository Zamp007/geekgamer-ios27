import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/models/device_models.dart';
import '../../core/models/mapping_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// Main Geekgamer Home Dashboard (`/home`) uniting:
/// - Connected Hardware Card (iPega PG-9116, ZJ-MB05/MB07, ZJ-GP05, HY_HITBOX, etc.)
/// - iOS 27 Native Mouse & Keyboard Status Strip (`GCMouse` / `GCKeyboard` / `PointerLock`)
/// - Operating Mode Switcher (Throne KBM / iOS Direct Play / Gamepad / Touchpad / Hitbox)
/// - Quick Feature Grid & Game Launcher
class HomePage extends StatelessWidget {
  final AppStore store;

  const HomePage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final device = store.bleManager.connectedDevice;
        final caps = store.inputService.capabilities;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.sports_esports, color: AppTheme.accentCyan),
                const SizedBox(width: 10),
                const Text(
                  'Geekgamer',
                  style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.5),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accentBlue.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    'iOS ${caps.osMajorVersion} KBM Ready',
                    style: const TextStyle(fontSize: 11, color: AppTheme.accentCyan),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Buscar Jogos',
                icon: const Icon(Icons.search),
                onPressed: () => Navigator.pushNamed(context, '/game_search'),
              ),
              IconButton(
                tooltip: 'Notificações',
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => Navigator.pushNamed(context, '/home_notify'),
              ),
              IconButton(
                tooltip: 'Mais & Conta',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.pushNamed(context, '/home_more'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildDeviceBanner(context, device),
              const SizedBox(height: 14),
              _buildIOS27PeripheralCard(context),
              const SizedBox(height: 14),
              if (device != null) _buildModeSelector(context, device),
              const SizedBox(height: 16),
              const Text(
                'Módulos e Ferramentas Completas',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _buildFeatureGrid(context, device),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Meus Jogos e Configurações',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/GameDepotPage'),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Biblioteca'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...store.games.map((game) => _buildGameTile(context, game)),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.accentBlue,
            onPressed: () => _showConnectDeviceDialog(context),
            icon: const Icon(Icons.bluetooth_searching),
            label: Text(device == null ? 'Conectar Dispositivo' : 'Trocar / Parear'),
          ),
        );
      },
    );
  }

  Widget _buildDeviceBanner(BuildContext context, ConnectedDeviceState? device) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: device == null
            ? Row(
                children: [
                  const Icon(Icons.bluetooth_disabled,
                      size: 44, color: Colors.white54),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nenhum dispositivo conectado',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text(
                          'Conecte um iPega PG-9116, ZJ-MB05, ZJ-GP05 ou HY_HITBOX via Bluetooth.',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => _showConnectDeviceDialog(context),
                    child: const Text('Conectar'),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 112,
                    height: 76,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.bgDark,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: SvgPicture.asset(
                      device.profile.svgAssetPath,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTheme.accentGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                device.name,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Modelo: ${device.profile.modelCode} • FW ${device.firmwareVersion} • Bateria ${device.batteryPercent}% • Slot #${device.activeOnboardSlot}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white70),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/devAbout'),
                              icon: const Icon(Icons.info_outline, size: 16),
                              label: const Text('Sobre'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => Navigator.pushNamed(context, '/ota'),
                              icon: const Icon(Icons.system_update, size: 16),
                              label: const Text('OTA'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/testPage'),
                              icon: const Icon(Icons.speed, size: 16),
                              label: const Text('Testar'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildIOS27PeripheralCard(BuildContext context) {
    final input = store.inputService;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.keyboard_alt_outlined,
                    color: AppTheme.accentCyan, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Reconhecimento Nativo iOS 27 (Mouse + Teclado + Controle)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: () => input.rescanPeripherals(),
                  child: const Text('Reescanear'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _statusChip(
                  icon: Icons.keyboard,
                  label: input.keyboardConnected
                      ? 'Teclado: ${input.keyboardVendor}'
                      : 'Teclado: Pronto (GCKeyboard)',
                  active: input.keyboardConnected,
                ),
                _statusChip(
                  icon: Icons.mouse,
                  label: input.mouseConnected
                      ? 'Mouse: ${input.mouseVendor}'
                      : 'Mouse: Pronto (GCMouse)',
                  active: input.mouseConnected,
                ),
                _statusChip(
                  icon: Icons.lock_outline,
                  label: input.pointerLocked
                      ? 'Pointer Lock: ATIVO'
                      : 'Pointer Lock: Livre',
                  active: input.pointerLocked,
                ),
                _statusChip(
                  icon: Icons.gamepad,
                  label: input.gamepadConnected
                      ? 'Controle: ${input.gamepadVendor}'
                      : 'MFi/HID: Aguardando',
                  active: input.gamepadConnected,
                ),
              ],
            ),
            if (input.pressedKeys.isNotEmpty ||
                input.pressedMouseButtons.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Teclas ativas: ${[...input.pressedKeys, ...input.pressedMouseButtons].join(" + ")}',
                style: const TextStyle(color: AppTheme.accentCyan, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusChip({
    required IconData icon,
    required String label,
    required bool active,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: active
            ? AppTheme.accentGreen.withValues(alpha: 0.16)
            : AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? AppTheme.accentGreen : AppTheme.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 14, color: active ? AppTheme.accentGreen : Colors.white60),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildModeSelector(BuildContext context, ConnectedDeviceState device) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Modo de Operação do Dispositivo',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: device.profile.supportedModes.map((mode) {
            final selected = device.activeMode == mode;
            return ChoiceChip(
              label: Text(_modeLabel(mode)),
              selected: selected,
              onSelected: (_) => store.switchOperatingMode(mode),
            );
          }).toList(),
        ),
      ],
    );
  }

  String _modeLabel(DeviceOperatingMode mode) {
    switch (mode) {
      case DeviceOperatingMode.throneKbm:
        return 'Throne (Teclado & Mouse)';
      case DeviceOperatingMode.iosDirectPlay:
        return 'iOS Direct Play';
      case DeviceOperatingMode.nativeGamepad:
        return 'Controle Nativo (MFi/HID)';
      case DeviceOperatingMode.switchMode:
        return 'Nintendo Switch';
      case DeviceOperatingMode.psMode:
        return 'PlayStation (PS4/PS5)';
      case DeviceOperatingMode.pcMode:
        return 'PC / X-Input';
      case DeviceOperatingMode.hitboxMode:
        return 'Hitbox Arcade';
    }
  }

  Widget _buildFeatureGrid(BuildContext context, ConnectedDeviceState? device) {
    final items = <_FeatureCardItem>[
      const _FeatureCardItem(
        title: 'Editor Throne KBM',
        subtitle: 'Mapeamento Teclado/Mouse + PG-9116',
        icon: Icons.grid_view_rounded,
        route: '/throneConfig',
        accent: AppTheme.accentCyan,
      ),
      const _FeatureCardItem(
        title: 'Direct Play iOS 27',
        subtitle: 'Toque Direto, Combos & Teste Live',
        icon: Icons.touch_app,
        route: '/gamepedConfig',
        accent: AppTheme.accentBlue,
      ),
      const _FeatureCardItem(
        title: 'Recuo Inteligente',
        subtitle: 'Press Gun + Flexible Gun',
        icon: Icons.gps_fixed,
        route: '/thronePressGun',
        accent: AppTheme.accentAmber,
      ),
      const _FeatureCardItem(
        title: 'Mouse & Teclado iOS 27',
        subtitle: 'DPI, Polling, Pointer Lock, Cursor',
        icon: Icons.mouse,
        route: '/keyboardParam',
        accent: AppTheme.accentGreen,
      ),
      const _FeatureCardItem(
        title: 'Editor de Macros',
        subtitle: 'Sequências, Loop e Importar Código',
        icon: Icons.bolt,
        route: '/macroEdit',
        accent: Colors.purpleAccent,
      ),
      const _FeatureCardItem(
        title: 'Controle & Curvas',
        subtitle: 'Zona Morta, Gatilhos, Vibração, Giro',
        icon: Icons.tune,
        route: '/EditConfigPage',
        accent: Colors.tealAccent,
      ),
      const _FeatureCardItem(
        title: 'Touchpad (ZJ-GP05)',
        subtitle: 'Layouts PS/NS e Curva Fina',
        icon: Icons.rectangle_outlined,
        route: '/touchpad/EditConfigPage',
        accent: Colors.lightBlueAccent,
      ),
      const _FeatureCardItem(
        title: 'Modo Hitbox Arcade',
        subtitle: 'SOCD, Trava Torneio & Fonte OLED',
        icon: Icons.sports_mma,
        route: '/hitbox_edit_config',
        accent: Colors.orangeAccent,
      ),
      const _FeatureCardItem(
        title: 'Guia iOS 27 & Zoom',
        subtitle: 'AssistiveTouch, Zoom e Ativação',
        icon: Icons.menu_book,
        route: '/TutorialPage',
        accent: Colors.pinkAccent,
      ),
      const _FeatureCardItem(
        title: 'Gerenciador Onboard',
        subtitle: 'Slots 1-8, Compartilhar e Importar',
        icon: Icons.memory,
        route: '/config_Manager',
        accent: Colors.indigoAccent,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 230,
        childAspectRatio: 1.75,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: items.length,
      itemBuilder: (context, idx) {
        final item = items[idx];
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.pushNamed(context, item.route),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(item.icon, color: item.accent, size: 22),
                      const Spacer(),
                      const Icon(Icons.chevron_right,
                          size: 16, color: Colors.white38),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(item.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(item.subtitle,
                      style:
                          const TextStyle(fontSize: 11, color: Colors.white60),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGameTile(BuildContext context, GameInfo game) {
    final selected = store.activeGameId == game.id;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: selected
              ? AppTheme.accentCyan.withValues(alpha: 0.25)
              : AppTheme.surfaceDark,
          child: Icon(
            game.supportsHitbox ? Icons.sports_mma : Icons.videogame_asset,
            color: selected ? AppTheme.accentCyan : Colors.white70,
          ),
        ),
        title: Text(game.title,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${game.category} • Esquema: ${game.bundleScheme}',
            style: const TextStyle(fontSize: 12)),
        trailing: Wrap(
          spacing: 6,
          children: [
            FilledButton.tonal(
              onPressed: () {
                store.selectGame(game.id);
                Navigator.pushNamed(
                  context,
                  game.supportsHitbox ? '/hitbox_edit_config' : '/throneConfig',
                );
              },
              child: const Text('Configurar'),
            ),
          ],
        ),
        onTap: () => store.selectGame(game.id),
      ),
    );
  }

  void _showConnectDeviceDialog(BuildContext context) {
    store.bleManager.startScan();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return AnimatedBuilder(
          animation: store.bleManager,
          builder: (ctx, _) {
            final ble = store.bleManager;
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.78,
              maxChildSize: 0.92,
              builder: (_, scroll) => Padding(
                padding: const EdgeInsets.all(16),
                child: ListView(
                  controller: scroll,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.bluetooth_searching,
                            color: AppTheme.accentCyan),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Conectar Dispositivo (BLE & Perfis Suportados)',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (ble.isScanning)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          TextButton(
                            onPressed: () => ble.startScan(),
                            child: const Text('Buscar'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (ble.discoveredDevices.isNotEmpty) ...[
                      const Text('Dispositivos Bluetooth Encontrados',
                          style: TextStyle(
                              fontSize: 13, color: AppTheme.accentCyan)),
                      const SizedBox(height: 6),
                      ...ble.discoveredDevices.map((d) => ListTile(
                            leading: const Icon(Icons.bluetooth,
                                color: AppTheme.accentCyan),
                            title: Text(d.name),
                            subtitle: Text(
                                '${d.matchedProfile?.displayName ?? "Dispositivo BLE"} • RSSI ${d.rssi} dBm'),
                            trailing: FilledButton(
                              onPressed: () async {
                                await ble.connectToPeripheral(d);
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: const Text('Parear'),
                            ),
                          )),
                      const Divider(),
                    ],
                    const Text(
                      'Modelos Suportados (Conexão Rápida / Pré-configuração)',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    ...SupportedDevicesCatalog.all.map((profile) {
                      final isIpega = profile.modelCode == 'PG-9116';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: SizedBox(
                            width: 48,
                            height: 40,
                            child: SvgPicture.asset(profile.svgAssetPath),
                          ),
                          title: Row(
                            children: [
                              Text(profile.displayName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              if (isIpega) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentGreen
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text('NOVO • iOS 27',
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.accentGreen)),
                                ),
                              ],
                            ],
                          ),
                          subtitle: Text(profile.descriptionPt,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11)),
                          trailing: FilledButton.tonal(
                            onPressed: () async {
                              await ble.connectVirtualDevice(profile);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: const Text('Selecionar'),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FeatureCardItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Color accent;

  const _FeatureCardItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.accent,
  });
}
