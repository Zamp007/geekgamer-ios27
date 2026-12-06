import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/ble/ble_manager.dart';
import 'core/input/ios27_input_service.dart';
import 'core/storage/app_store.dart';
import 'core/theme/app_theme.dart';
import 'features/device/device_pages.dart';
import 'features/direct_play/direct_play_pages.dart';
import 'features/game_depot/game_depot_pages.dart';
import 'features/gamepad/gamepad_suite_pages.dart';
import 'features/hitbox/hitbox_page.dart';
import 'features/home/home_page.dart';
import 'features/throne/keyboard_mouse_param_page.dart';
import 'features/throne/press_gun_page.dart';
import 'features/throne/throne_config_page.dart';
import 'features/touchpad/touchpad_page.dart';
import 'shared/widgets/custom_mouse_overlay.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(
    bleManager: BleManager(),
    inputService: IOS27InputService(),
  );
  store.initialize();
  runApp(GeekgamerApp(store: store));
}

class GeekgamerApp extends StatelessWidget {
  final AppStore store;

  const GeekgamerApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'Geekgamer',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildDarkTheme(),
          locale: Locale(store.localeCode),
          supportedLocales: const [
            Locale('pt'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            return MouseEventCaptureLayer(
              inputService: store.inputService,
              cursorStyle: store.kbmParams.cursorStyle,
              showVirtualCursor: store.inputService.mouseConnected &&
                  !store.inputService.pointerLocked,
              child: child ?? const SizedBox.shrink(),
            );
          },
          initialRoute: '/home',
          routes: {
            '/home': (_) => HomePage(store: store),
            '/throneConfig': (_) => ThroneConfigPage(store: store),
            '/thronePressGun': (_) => PressGunPage(store: store),
            '/flexGunPage': (_) => PressGunPage(store: store),
            '/keyboardParam': (_) => KeyboardMouseParamPage(store: store),
            '/gamepedConfig': (_) => DirectPlayConfigPage(store: store),
            '/directConfigEdit': (_) => ThroneConfigPage(store: store),
            '/directAdFun': (_) => DirectPlayConfigPage(store: store),
            '/EditConfigPage': (_) => GamepadConfigSuitePage(store: store),
            '/macroEdit': (_) => MacroEditorPage(store: store),
            '/ThroneMacroEditPage': (_) => MacroEditorPage(store: store),
            '/config_Manager': (_) => ConfigManagerPage(store: store),
            '/touchpad/EditConfigPage': (_) => TouchpadConfigPage(store: store),
            '/hitbox_edit_config': (_) => HitboxConfigPage(store: store),
            '/hitboxTournamentLock': (_) => HitboxConfigPage(store: store),
            '/testPage': (_) => LiveInputTestPage(store: store),
            '/twoTestPage': (_) => LiveInputTestPage(store: store),
            '/devAbout': (_) => DeviceAboutPage(store: store),
            '/ota': (_) => OtaUpgradePage(store: store),
            '/home_more': (_) => MoreSettingsPage(store: store),
            '/account_set': (_) => MoreSettingsPage(store: store),
            '/home_notify': (_) => const NotificationsPage(),
            '/GameDepotPage': (_) => GameDepotPage(store: store),
            '/game_search': (_) => GameDepotPage(store: store),
            '/TutorialPage': (_) => const TutorialsAndZoomGuidePage(),
            '/iosMapModePage': (_) => const TutorialsAndZoomGuidePage(),
            '/wiredAct': (_) => const ActivationGuidePage(),
            '/wireless': (_) => const ActivationGuidePage(),
          },
        );
      },
    );
  }
}
