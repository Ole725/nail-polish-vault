# Nail Polish Vault

[![License: MIT](https://img.shields.io/badge/License-MIT-E6A4B4.svg)](LICENSE)

**Nail Polish Vault** ist eine 100 % lokale, kostenlose Open-Source-Android-App (0 € laufende Kosten, kein Login, keine Cloud) zur Verwaltung einer Nagellack-Sammlung – entwickelt mit **Flutter (Material 3)** und **SQLite**.

## Features

- **OLED-Schwarz-Design (`#000000` / `#121212` / `#1A1A1A`)**: Maximaler Kontrast, damit die Nagellackfarben im Mittelpunkt stehen.
- **Sammlung**: Live-Suche & Filter nach **Farbfamilie**, **Finish**, **Marke** und **Zustand**.
- **3×5-Tray-Raster (15 Fächer pro Tray)**: Beliebig viele physische (z. B. 3D-gedruckte) Trays anlegen, benennen und Lacke per **Tap** oder **Drag-and-Drop** zuweisen, atomar tauschen oder entfernen.
- **Wunschliste (strikt getrennt)**: Eigene Verwaltung inkl. Shop-Links & Fotos sowie Ein-Klick-Transfer **„Gekauft → in Sammlung verschieben“** mit optionaler direkter Fach-Auswahl im 3×5-Tray.
- **Barcode-Scanner & Duplikat-Check**: Lokales Scannen via `mobile_scanner` (ML Kit), sofortige Duplikat-Prüfung inkl. Anzeige von Tray & Fach sowie optionaler, kostenloser Produktvorschlag über die offene **Open Beauty Facts API** (funktioniert komplett offline-first).
- **4 feste Foto-Slots pro Lack**: *Flasche*, *Farbe / Swatch*, *Auf den Nägeln* und *Freies Foto* – komprimiert im lokalen App-Speicher abgelegt.
- **Komplettes ZIP-Backup & Restore**: Exportiert die SQLite-Datenbank inklusive aller lokalen Fotos als eine einzige `.zip`-Datei über den Android-Teilen-Dialog und stellt Backups sicher wieder her.

## Projektstruktur

```text
lib/
├── main.dart                         # Einstiegspunkt & OLED System-UI
├── theme/app_theme.dart              # OLED-Schwarz Material-3-Theme
├── models/                           # NailPolish (inkl. Enums) & PolishTray (3×5)
├── data/                             # SQLite DatabaseHelper & VaultController
├── services/                         # PhotoStorage, OpenBeautyFacts & ZIP BackupService
├── widgets/                          # Swatch, ColorPicker, 4-Foto-Slots, PolishCard, SlotPicker
└── screens/                          # Sammlung, Trays, Wunschliste, Einstellungen, Detail, Form, Scanner
```

## Entwicklung & Build

```bash
# Umgebung prüfen
flutter doctor -v

# Abhängigkeiten laden, analysieren & testen
flutter pub get
flutter analyze
flutter test

# Im Android-Emulator starten
android emulator start medium_phone
flutter run

# Fertige Release-APK für das Smartphone bauen
flutter build apk --release
# -> build/app/outputs/flutter-apk/app-release.apk
```

## Lizenz

Veröffentlicht unter der [MIT-Lizenz](LICENSE).
