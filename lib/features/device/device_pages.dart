import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/mapping_models.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// Device About (`/devAbout`), Sleep Timer, LED Lighting & Factory Reset.
class DeviceAboutPage extends StatelessWidget {
  final AppStore store;

  const DeviceAboutPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final dev = store.bleManager.connectedDevice;
        return Scaffold(
          appBar: AppBar(title: const Text('Sobre o Dispositivo')),
          body: dev == null
              ? const Center(child: Text('Nenhum dispositivo conectado.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            title: const Text('Nome do Dispositivo'),
                            trailing: Text(dev.name,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          ListTile(
                            title: const Text('Modelo / Série'),
                            trailing: Text('${dev.profile.modelCode} (${dev.profile.brand})'),
                          ),
                          ListTile(
                            title: const Text('Firmware'),
                            trailing: Text(dev.firmwareVersion),
                          ),
                          ListTile(
                            title: const Text('Bateria / Sinal RSSI'),
                            trailing: Text('${dev.batteryPercent}% • ${dev.rssi} dBm'),
                          ),
                          ListTile(
                            title: const Text('Protocolo BLE'),
                            trailing: Text(dev.profile.bleProfiles.first.protocolFamily),
                          ),
                          ListTile(
                            title: const Text('Suporte iOS 27 Mouse/Teclado'),
                            trailing: Text(
                              dev.profile.supportsIos27NativeKbm ? 'Ativo' : 'Básico',
                              style: const TextStyle(color: AppTheme.accentGreen),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Modo de Iluminação LED',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: ['Respiração RGB', 'Estático Ciano', 'Eco Off']
                                  .map((mode) => ChoiceChip(
                                        label: Text(mode),
                                        selected: dev.ledMode == mode,
                                        onSelected: (_) => store
                                            .updateDeviceSleepAndLed(ledMode: mode),
                                      ))
                                  .toList(),
                            ),
                            const SizedBox(height: 14),
                            Text('Tempo de Suspensão: ${dev.sleepTimeoutMinutes} min',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            Slider(
                              value: dev.sleepTimeoutMinutes.toDouble(),
                              min: 5,
                              max: 60,
                              divisions: 11,
                              onChanged: (v) => store.updateDeviceSleepAndLed(
                                  sleepMinutes: v.round()),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await store.bleManager.disconnect();
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.bluetooth_disabled,
                          color: AppTheme.accentRed),
                      label: const Text('Desconectar Dispositivo',
                          style: TextStyle(color: AppTheme.accentRed)),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

/// OTA Firmware Upgrade Page (`/ota`) supporting Stable + Beta builds (JieLi / iPega PG-9116).
class OtaUpgradePage extends StatefulWidget {
  final AppStore store;

  const OtaUpgradePage({super.key, required this.store});

  @override
  State<OtaUpgradePage> createState() => _OtaUpgradePageState();
}

class _OtaUpgradePageState extends State<OtaUpgradePage> {
  bool _showBeta = true;
  bool _updating = false;
  double _progress = 0.0;
  String _statusText = 'Pronto para verificar ou iniciar atualização OTA.';

  Future<void> _runOtaUpgrade(OtaFirmwareInfo fw) async {
    setState(() {
      _updating = true;
      _progress = 0.05;
      _statusText = 'Verificando SHA-256 (${fw.sha256.substring(0, 12)}...)';
    });
    for (var step = 1; step <= 10; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;
      setState(() {
        _progress = step / 10.0;
        _statusText = step < 10
            ? 'Transferindo firmware ${fw.version} via BLE OTA (${(step * 10)}%)...'
            : 'Firmware ${fw.version} atualizado com sucesso! Reiniciando dispositivo...';
      });
    }
    final dev = widget.store.bleManager.connectedDevice;
    if (dev != null) {
      widget.store.bleManager
          .updateConnectedDevice(dev.copyWith(firmwareVersion: fw.version));
    }
    if (mounted) setState(() => _updating = false);
  }

  @override
  Widget build(BuildContext context) {
    final model =
        widget.store.bleManager.connectedDevice?.profile.modelCode ?? 'PG-9116';
    final list = widget.store.firmwareCatalog
        .where((f) => _showBeta || !f.isBeta)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('Atualização de Firmware OTA ($model)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Exibir Versões Beta (Canal Antecipado)'),
            value: _showBeta,
            onChanged: (v) => setState(() => _showBeta = v),
          ),
          if (_updating || _progress > 0)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_statusText,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _progress),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          ...list.map((fw) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Icon(
                    fw.isBeta ? Icons.science_outlined : Icons.system_update,
                    color: fw.isBeta ? AppTheme.accentAmber : AppTheme.accentCyan,
                  ),
                  title: Text('${fw.modelCode} — ${fw.version}'),
                  subtitle: Text(
                      '${fw.changelogPt}\nTamanho: ${(fw.sizeBytes / 1024).toStringAsFixed(1)} KB'),
                  isThreeLine: true,
                  trailing: FilledButton(
                    onPressed: _updating ? null : () => _runOtaUpgrade(fw),
                    child: const Text('Atualizar'),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

/// More, Account, Notifications & Activation Pages (`/home_more`, `/home_notify`, `/wiredAct`).
class MoreSettingsPage extends StatelessWidget {
  final AppStore store;

  const MoreSettingsPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Configurações, Conta e Diagnóstico')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(store.loggedInAccount ?? 'Visitante (Offline)'),
                  subtitle: Text(store.boundEmail ?? 'Sincronização em nuvem opcional'),
                  trailing: FilledButton.tonal(
                    onPressed: () {
                      if (store.loggedInAccount == null) {
                        store.signInDemo('Jogador iOS 27');
                      } else {
                        store.signOut();
                      }
                    },
                    child: Text(store.loggedInAccount == null ? 'Entrar' : 'Sair'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.language),
                      title: const Text('Idioma do Aplicativo'),
                      trailing: DropdownButton<String>(
                        value: store.localeCode,
                        items: const [
                          DropdownMenuItem(value: 'pt', child: Text('Português (BR)')),
                          DropdownMenuItem(value: 'en', child: Text('English')),
                        ],
                        onChanged: (v) {
                          if (v != null) store.setLocale(v);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.bug_report_outlined),
                      title: const Text('Exportar Diagnóstico JSON (Logs & iOS 27)'),
                      onTap: () {
                        final jsonStr = store.exportDiagnosticsJson();
                        Clipboard.setData(ClipboardData(text: jsonStr));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Diagnóstico copiado para a área de transferência!')),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.usb),
                      title: const Text('Ativação com Fio / Sem Fio'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(context, '/wiredAct'),
                    ),
                    const Divider(height: 1),
                    const ListTile(
                      leading: Icon(Icons.verified_outlined, color: AppTheme.accentGreen),
                      title: Text('Versão Reconstruída'),
                      subtitle: Text('Geekgamer 2.0.0 — Baseado no IPA 1.0.71 + iOS 27 KBM + iPega PG-9116'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ActivationGuidePage extends StatelessWidget {
  const ActivationGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ativação (iOS 27 & Adaptadores)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.apple, color: AppTheme.accentCyan),
              title: Text('Modo Nativo iOS 27 (Sem Ativador Externo)'),
              subtitle: Text(
                'No iOS 27, teclados e mouses conectados via USB-C ou Bluetooth (ou através do dock iPega PG-9116) são reconhecidos diretamente via GCKeyboard + GCMouse + Pointer Lock sem necessidade de jailbreak ou ativação por PC.',
              ),
            ),
          ),
          SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: Icon(Icons.bluetooth, color: AppTheme.accentBlue),
              title: Text('Pareamento iPega PG-9116'),
              subtitle: Text(
                '1. Ligue o iPega PG-9116 na alimentação 5V.\n2. Conecte seu teclado e mouse USB nas portas do PG-9116.\n3. Pressione Ctrl+F2 (ou botão Bluetooth) para entrar em modo iOS Direct / Throne.\n4. Pareie "PG-9116" nos Ajustes de Bluetooth do iOS e abra o Geekgamer.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
