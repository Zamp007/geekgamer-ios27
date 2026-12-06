import 'package:flutter/material.dart';
import '../../core/storage/app_store.dart';
import '../../core/theme/app_theme.dart';

/// Game Depot & Search (`/GameDepotPage`, `/game_search`).
class GameDepotPage extends StatefulWidget {
  final AppStore store;

  const GameDepotPage({super.key, required this.store});

  @override
  State<GameDepotPage> createState() => _GameDepotPageState();
}

class _GameDepotPageState extends State<GameDepotPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final games = widget.store.games
        .where((g) =>
            _query.isEmpty ||
            g.title.toLowerCase().contains(_query.toLowerCase()) ||
            g.category.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca de Jogos & Presets Oficiais')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar jogo (PUBG, CODM, Free Fire, Street Fighter...)',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: games.length,
              itemBuilder: (context, idx) {
                final g = games[idx];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.videogame_asset,
                        color: AppTheme.accentCyan),
                    title: Text(g.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${g.category} • ${g.supportsKbm ? "Teclado/Mouse (PG-9116)" : ""} ${g.supportsHitbox ? "Hitbox" : ""}',
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () {
                        widget.store.selectGame(g.id);
                        Navigator.pushNamed(
                          context,
                          g.supportsHitbox
                              ? '/hitbox_edit_config'
                              : '/throneConfig',
                        );
                      },
                      child: const Text('Abrir Preset'),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tutorials & iOS 27 Zoom / AssistiveTouch Guide (`/TutorialPage`, `/iosMapModePage`)
/// displaying the authentic extracted `iosZoom_1..5.png` guides.
class TutorialsAndZoomGuidePage extends StatelessWidget {
  const TutorialsAndZoomGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tutoriais — iOS 27, iPega PG-9116 e Zoom')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('1. Suporte Nativo iOS 27 (Mouse + Teclado)',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accentCyan)),
                  SizedBox(height: 6),
                  Text(
                    '• Conecte teclado e mouse no adaptador iPega PG-9116 ou diretamente no iPhone/iPad (USB-C / Bluetooth).\n'
                    '• O motor IOS27MouseKeyboardManager captura eventos GCKeyboard e GCMouse em tempo real, com suporte a Pointer Lock e 5 botões de mouse.\n'
                    '• Acesse "Mouse & Teclado iOS 27" para ajustar DPI, sensibilidade X/Y, taxa de polling e estilo do cursor.',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('2. Guia de Permissão de Zoom / AssistiveTouch (Modo Throne Hardware)',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SizedBox(
            height: 210,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: List.generate(5, (i) {
                final step = i + 1;
                return Container(
                  width: 220,
                  margin: const EdgeInsets.only(right: 10),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Expanded(
                          child: Image.asset(
                            'assets/images/throne_zoom/iosZoom_$step.png',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, __, ___) => const Center(
                                child: Icon(Icons.image_outlined)),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text('Passo Zoom #$step',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificações & Avisos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.new_releases, color: AppTheme.accentCyan),
              title: Text('Suporte a iOS 27 e iPega PG-9116 Ativado'),
              subtitle: Text(
                'Reconhecimento nativo de teclado e mouse (GCKeyboard/GCMouse/Pointer Lock) e perfil completo para iPega PG-9116 disponíveis.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
