# Geekgamer iOS — Reconstrução Completa (iOS 27 KBM + iPega PG-9116)

Projeto Flutter + Swift nativo reconstruído a partir da análise estática via **REA (Reverse Engineer Anything)** do pacote `Geekgamer.ipa` (v1.0.71, `com.geekwon.geekgamer`, SHA-256 `fd796d0707f8252dbbfeb7cc2750ad0836b5425d9c89bc2cc7fd2537fd0e1068`).

## Evidências REA (Proveniência)
- **IPA Inventory**: `ev_d86e5ff3285837f68779ac78c2d8a63a012fa447d872ee64e46a343f1c3f575a` (221 arquivos, 0 contradições de integridade)
- **Apple Application Graph**: `ev_2ad60ed741f2601d83e42d5677f76815e2a02af0ffd8ae3fd0c48990bb6d138f` (`Payload/Runner.app`, Flutter + Dart AOT + Swift/ObjC Runner)
- **Binary Hardening (`Runner` & `App`)**: `ev_b5b37c6ec29d703da1d4bb7e157d4e258ccda2b0a93ee80989dd244a4859163f` e `ev_dc0799e7881d199fdfe43c2e370412419791999a90ed126a3bc56061489fcad2` (`cryptid=0`, arm64)
- **Mach-O Function Starts (`Runner`)**: `ev_77b62db647d348a96010cec535f8485029d431b0ee284d667e9a6145d11b8f86` (2.784 funções)
- **Pacote completo exportado**: `rea_evidence_bundle.json`

## Recursos Implementados

### 1. Suporte Nativo iOS 27 — Reconhecimento de Mouse e Teclado
- **`ios/Runner/Input/IOS27MouseKeyboardManager.swift`**:
  - `GCKeyboard` (`GCKeyboardDidConnect` / `GCKeyboardDidDisconnect` / `keyChangedHandler` com mapeamento USB HID + modificadores)
  - `GCMouse` (`GCMouseDidConnect` / `GCMouseDidDisconnect` / `mouseMovedHandler` raw delta X/Y, roda de rolagem, botões esquerdo/direito/meio + botões laterais auxiliares)
  - `GeekgamerViewController.prefersPointerLocked` (`setNeedsUpdateOfPrefersPointerLocked`) para travamento de ponteiro FPS
  - `UIHoverGestureRecognizer` fallback para eventos indiretos no iPadOS/iOS 27
- **`ios/Runner/Info.plist`**: `UIApplicationSupportsIndirectInputEvents = true`, `GCSupportsControllerUserInteraction = true`, `GCSupportedGameControllers`, `UIBackgroundModes = bluetooth-central`
- **`lib/core/input/ios27_input_service.dart`** & **`lib/shared/widgets/custom_mouse_overlay.dart`**:
  - Ponte reativa em tempo real para captura de teclas, cursor virtual configurável e tela de parâmetros iOS 27 (`/keyboardParam`).

### 2. Suporte Completo ao iPega PG-9116
- Perfil completo `SupportedDevicesCatalog.ipega9116` (`PG-9116`) com detecção BLE automática (`PG-9116`, `PG9116`, `iPega-9116`, `ShootingPlus`).
- Perfis GATT BLE suportados: `FFF0/FFF1/FFF2`, `FFE0/FFE1/FFE2`, `AE40/AE41/AE42` e `1812` HID.
- Protocolo binário com enquadramento `0xAB 0x91` e checksum XOR (`lib/core/protocol/hardware_protocol.dart`).
- Esquema vetorial dedicado em `assets/images/roc/PG-9116.svg`.
- Suporte a Modo Throne (Teclado & Mouse), Direct Play iOS, Smart Recoil, Flexible Gun, 8 Slots Onboard, Macros, Combos e OTA.

### 3. Todas as Demais Funções do Geekgamer
- **Todos os dispositivos originais**: `ZJ-MB05`, `ZJ-MB06/MB07`, `ZJ-GP05` (`PS`/`NS`/Touchpad), `HY_HITBOX`/`v3`, `ZJ-AB05`/`Q`/`X`, `ZJ-AB08`, `ZJ-M20`/`M20BT`, `ZJ-GM7`, `ZJ-JG07B`/`ZPH`.
- **Editor Throne KBM (`/throneConfig`)**: Arrastar e soltar teclas, captura ao vivo iOS 27, Turbo Hz, Mira Mouse, Alternar Cursor, Hip-Fire Pause.
- **Smart Recoil / Press Gun & Flexible Gun (`/thronePressGun`)**: Perfis por arma, recuo em pé/agachado/deitado/2x/4x, desvio horizontal e recuo dinâmico.
- **iOS Direct Play (`/gamepedConfig`)** & **Teste Live (`/testPage`)**: Mira em cruz (`CrossLinePainter`), telemetria de mouse/teclado/controle e console de pacotes BLE.
- **Controle Avançado (`/EditConfigPage`)**: Curva Bézier interativa de analógicos + Zona Morta, Gatilhos L2/R2 + Hair-Trigger, Vibração CoreHaptics/BLE, Giroscópio com correção de drift e Teclas Combo.
- **Editor de Macros (`/macroEdit`)**: Até 16 macros, passos temporizados e modos Uma Vez / Segurar Loop / Alternar Loop.
- **Gerenciador Onboard & Compartilhamento (`/config_Manager`)**: Slots 1–8 e importação/exportação por código Base64.
- **Touchpad (`/touchpad/EditConfigPage`)**: Layouts autênticos `ZJ-GP05_PS/NS` e `common_PS/NS`.
- **Hitbox Arcade (`/hitbox_edit_config`)**: SOCD (Neutro/Up/Last Input), Trava de Torneio, Debounce e Upload de Fonte OLED (`OPPOSans20-ExtraLight.ttf`).
- **Firmware OTA (`/ota`)**, **Sobre o Dispositivo (`/devAbout`)**, **Biblioteca de Jogos (`/GameDepotPage`)**, **Tutoriais & Guia Zoom iOS (`/TutorialPage`)** e **Ativação (`/wiredAct`)**.

## Como Gerar a IPA Sem Assinatura via GitHub Actions (Pronta para GBox)

O repositório já inclui o workflow macOS pronto em `.github/workflows/ios-unsigned-release.yml`:

1. Crie um repositório no GitHub e envie o conteúdo desta pasta (`reconstructed/`) para a branch `main`.
2. No GitHub, abra a aba **Actions** → **iOS Unsigned Release IPA (GBox Ready)** → clique em **Run workflow** (ou crie uma tag `v2.0.0`).
3. O runner `macos-latest` executa automaticamente:
   - `flutter create --platforms=ios` + `scripts/prepare_ios_project.rb` (integra os arquivos Swift iOS 27, `Info.plist`, `Podfile`, `GeekgamerViewController` e o ícone original)
   - `flutter analyze` & `flutter test`
   - `pod install` & `flutter build ios --release --no-codesign`
   - `scripts/build_unsigned_ipa.sh` → gera `Geekgamer-iOS27-PG9116-<tag>-unsigned.ipa` (sem `_CodeSignature`, pronto para assinatura no **GBox**)
4. Baixe a `.ipa` na aba **Releases** (ou em **Artifacts** da execução) diretamente no iPhone e instale pelo **GBox**.

## Como Compilar Localmente no macOS (Xcode + Flutter)
```bash
flutter create --platforms=ios --org com.geekwon --project-name geekgamer .
ruby scripts/prepare_ios_project.rb
flutter pub get
cd ios && pod install && cd ..
flutter test
flutter build ios --release --no-codesign
./scripts/build_unsigned_ipa.sh
```
