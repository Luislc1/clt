# Setup — do clone ao app no celular

O repositório já traz as pastas nativas (`android/`, `ios/`), os ícones gerados e as permissões configuradas.

## 1. Requisitos

- Flutter 3.50+ (Dart 3.14+). A UI usa `package:material_ui`.
- Android: SDK com a plataforma **API 37** instalada (o `permission_handler_android` compila contra ela). `minSdk` do app: 24.
- iOS: Xcode 27+, alvo iOS 15.0. As dependências nativas vêm pelo **Swift Package Manager** (não precisa de CocoaPods).

## 2. Rodar

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

No primeiro uso, o app pede a chave da IA: Gemini (aistudio.google.com/apikey), OpenAI ou compatível (platform.openai.com/api-keys) ou Claude (platform.claude.com). Dá para pular e lançar só manualmente; o serviço, o modelo e o prompt mudam depois em Ajustes.

## 3. O que já está configurado

### Android (`android/app/src/main/AndroidManifest.xml`)
- `RECORD_AUDIO` e `INTERNET`.
- `<queries>` com `android.speech.RecognitionService` (Android 11+, para o `speech_to_text` achar o reconhecedor).
- Nome exibido **CLT**, ícone adaptável (moeda em traço sobre amarelo em degradê) e monocromático (Android 13+).
- Tela de abertura no fundo do tema claro (`@color/splash_background`, `#F4F6F1`) e `#050505` quando o sistema está no modo escuro (`values-night`), inclusive no Android 12+ (`values-v31`).
- `android/app/build.gradle.kts`: `minSdk = maxOf(flutter.minSdkVersion, 24)` e `compileSdk = maxOf(flutter.compileSdkVersion, 37)`.

### iOS (`ios/Runner/Info.plist`)
- `CFBundleDisplayName` = CLT.
- `NSMicrophoneUsageDescription` e `NSSpeechRecognitionUsageDescription` em português.
- Tela de abertura com a cor de fundo do sistema (`systemBackgroundColor`: branca, ou preta no modo escuro).
- Ícone com variante para o modo escuro do iOS 18+ (moeda amarela; `image_path_ios_dark_transparent`).

O backup (Ajustes → Seus dados) usa o seletor de arquivos do sistema pelo `file_picker`: não precisa de permissão nem de configuração no `Info.plist` ou no `AndroidManifest.xml`.

A permissão de microfone é pedida pelo `speech_to_text` ao gravar pela primeira vez. O `permission_handler` só abre os ajustes do aparelho se ela for negada, então **não** é preciso configurar macros `PERMISSION_*` no Podfile.

## 4. Ícone do app

Os ícones nativos atuais vieram do pacote do IconKitchen em `../icones_clt/` (fundo amarelo em degradê com a moeda em traço), copiados à mão:

- Android: `mipmap-*/ic_launcher*.png` e `mipmap-anydpi-v26/ic_launcher.xml`. A moeda está no `ic_launcher_background` (o foreground do pacote é transparente). O `ic_launcher_monochrome` é o de `assets/brand/`, porque o do pacote veio vazio.
- iOS: `AppIcon.appiconset` com os PNGs claros do pacote, sem canal alpha (a App Store recusa o 1024 com alpha). A variante escura continua a de `assets/brand/`.

**Não rode `dart run flutter_launcher_icons`** sem antes atualizar `assets/brand/`: ele sobrescreve esses arquivos com o desenho antigo. Para gerar a partir de `assets/brand/`:

```bash
python3 -m venv .venv && .venv/bin/pip install pillow
.venv/bin/python tool/make_brand.py assets/brand   # regera PNGs e SVGs
dart run flutter_launcher_icons                    # aplica no Android e no iOS
```

## 5. Instalar no seu celular sem loja

- Android: `flutter build apk --release` e instale o `build/app/outputs/flutter-apk/app-release.apk`. Para release assinado, configure um keystore em `android/app/build.gradle.kts` (hoje o release usa a chave de debug).
- iOS: abra `ios/Runner.xcworkspace` no Xcode, escolha seu time em *Signing & Capabilities* e rode `flutter run --release` com o iPhone conectado (perfil pessoal vale 7 dias; com conta de desenvolvedor, 1 ano).

## 6. Verificado neste repositório

- `flutter analyze`: sem problemas.
- `flutter test`: 489 testes passando (unidade, repositório com SQLite de verdade e widget), todos no estilo AAA.
- `flutter build apk --debug`: ok.
- `flutter build ios --debug --no-codesign`: ok.
