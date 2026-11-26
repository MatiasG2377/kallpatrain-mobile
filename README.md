# kallpaTrain App (Flutter)

Aplicación móvil de **kallpaTrain** desarrollada con **Flutter**.

## Requisitos Previos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.x+)
- Android Studio / SDK de Android (para emulador o dispositivo físico Android)
- Xcode (solo en macOS, para simulador o build de iOS)

Verifica tu entorno con:

```bash
flutter doctor
```

## Desarrollo Local

### 1. Instalar dependencias

```bash
flutter pub get
```

### 2. Configurar la URL del Backend (`API_BASE_URL`)

La app lee `API_BASE_URL` en tiempo de compilación mediante `--dart-define` (ver `lib/core/api_config.dart`):

- **Emulador Android (apuntando a `localhost:8000` en tu PC):**
  ```bash
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
  ```
- **Simulador iOS / Desktop / Web:**
  ```bash
  flutter run --dart-define=API_BASE_URL=http://localhost:8000
  ```
- **Dispositivo físico (misma red Wi-Fi):**
  ```bash
  flutter run --dart-define=API_BASE_URL=http://<IP_LOCAL_DE_TU_PC>:8000
  ```

### 3. Ejecutar pruebas y análisis estático

```bash
flutter analyze
flutter test
```

## Despliegue (Release)

### Android (Google Play Store)

1. Configura tu keystore de firma y `android/key.properties` siguiendo la [guía oficial de Flutter para Android](https://docs.flutter.dev/deployment/android).
2. Genera el App Bundle (`.aab`):
   ```bash
   flutter build appbundle --release --dart-define=API_BASE_URL=https://tu-api.com
   ```
   O genera un APK directo:
   ```bash
   flutter build apk --release --dart-define=API_BASE_URL=https://tu-api.com
   ```

### iOS (App Store / TestFlight)

> Requiere macOS con Xcode y cuenta de Apple Developer.

1. Verifica el Bundle ID y certificados en `ios/Runner.xcworkspace`.
2. Compila el IPA:
   ```bash
   flutter build ipa --release --dart-define=API_BASE_URL=https://tu-api.com
   ```
3. Sube el archivo desde `build/ios/ipa/` a App Store Connect mediante Transporter o Xcode.
