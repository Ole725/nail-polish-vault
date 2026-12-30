# Nail Polish Vault

Komplett lokale, kostenlose Android-App (0 € laufende Kosten, keine Cloud-APIs) zur Verwaltung einer Nagellack-Sammlung – entwickelt mit Flutter.

## Entwicklungsumgebung (Pop!_OS / Linux)

Installierte lokale Werkzeuge:

- **Flutter SDK**: `~/development/flutter`
- **OpenJDK 17 (Temurin)**: `~/development/jdk-17`
- **Android SDK & Emulator**: `~/Android/Sdk`
- **Android CLI (`android`)**: `~/.local/bin/android`

### Umgebung prüfen

```bash
flutter doctor -v
```

### App lokal im Emulator testen

```bash
# Emulator starten
android emulator start medium_phone

# App starten (mit Hot Reload)
flutter run
```

### Tests & statische Analyse

```bash
flutter analyze
flutter test
```

### APK für das Smartphone erstellen

```bash
flutter build apk --release
# Ausgabe: build/app/outputs/flutter-apk/app-release.apk
```
