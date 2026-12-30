# Nail Polish Vault

[![License: MIT](https://img.shields.io/badge/License-MIT-D63252.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50-1FA67A.svg?logo=flutter&logoColor=white)](https://flutter.dev)
[![Android](https://img.shields.io/badge/Android-100%25_Offline-9E5CF6.svg?logo=android&logoColor=white)](#installation--build)
[![Costs](https://img.shields.io/badge/Laufende_Kosten-0_€-D9B24C.svg)](#datenschutz--offline-first)

**Nail Polish Vault** ist eine **100 % lokale, kostenlose Open-Source-Android-App** (0 € laufende Kosten, kein Login, keine Cloud, keine Werbung) zur stilvollen Verwaltung einer Nagellack-Sammlung – inklusive **3×5-Tray-Raster** für physische (z. B. 3D-gedruckte) Organizer-Trays, **Barcode-Scanner mit Duplikat-Check**, **4 Foto-Slots** und komplettem **ZIP-Backup**.

---

## Screenshots

<p align="center">
  <table>
    <tr>
      <td align="center" width="20%">
        <img src="docs/screenshots/01_sammlung.png" alt="Sammlung" width="180"/><br/>
        <b>Sammlung</b><br/>
        <sub>Suche & Filter auf OLED-Schwarz</sub>
      </td>
      <td align="center" width="20%">
        <img src="docs/screenshots/02_trays_3x5_smaragd.png" alt="3x5 Tray-Raster" width="180"/><br/>
        <b>3×5-Trays</b><br/>
        <sub>Tap & Drag-and-Drop</sub>
      </td>
      <td align="center" width="20%">
        <img src="docs/screenshots/03_detail_fotos.png" alt="Lack-Details & 4 Foto-Slots" width="180"/><br/>
        <b>4 Foto-Slots</b><br/>
        <sub>Flasche, Swatch, Nägel, Frei</sub>
      </td>
      <td align="center" width="20%">
        <img src="docs/screenshots/04_wunschliste.png" alt="Wunschliste" width="180"/><br/>
        <b>Wunschliste</b><br/>
        <sub>1-Tap Kauf-Transfer</sub>
      </td>
      <td align="center" width="20%">
        <img src="docs/screenshots/05_backup_design.png" alt="Design & ZIP-Backup" width="180"/><br/>
        <b>Design & Backup</b><br/>
        <sub>4 Akzente & ZIP-Export</sub>
      </td>
    </tr>
  </table>
</p>

---

## Highlights & Funktionsumfang

### OLED-Schwarz-Design mit Juwelen-Akzenten
- Echtes **OLED-Schwarz (`#000000`)** als Hintergrund mit sehr dunklen Karten (`#111111` / `#181818`), damit jede einzelne Nagellackfarbe maximal leuchtet.
- **4 wählbare Akzentfarben** direkt in den Einstellungen: **Bordeaux-Rot**, **Smaragd-Grün**, **Königs-Lila** und **Champagner-Gold**.

### Sammlung (Suchen & Filtern)
- Vollständige Verwaltung aller eigenen Nagellacke: Name, Marke, Farbnummer, EAN-Barcode, Kaufdatum, Preis, Farb-Hexcode (mit manuellem HSV-Farbwähler & Vorlagen), Farbfamilie, Finish (*Crème, Glitzer, Holo, Metallic, Matt, Schimmer, Jelly, Chrom, Magnetic/Cat Eye, Top/Base Coat, Pflege*), Füllstand, Zustand (*Gut / Eingetrocknet*), Deckkraft (*1–3 Schichten*), Bewertung (*1–5 Sterne*), Notizen & anklickbare Online-Shop-Links.
- Live-Suche über alle Felder sowie Filter nach **Farbfamilie**, **Finish**, **Marke** und **Zustand**.

### Physische 3×5-Trays (15 Fächer pro Tray)
- Beliebig viele physische **3×5-Trays** anlegen, benennen (z. B. *„Tray 1 – Turnier-Rot & Bordeaux“*, *„Tray 2 – Smaragd, Lila & Abend“*) und verwalten.
- Jedes Tray zeigt alle 15 Fächer (`R1·F1` bis `R3·F5`) mit der jeweiligen Lackfarbe als leuchtendem Swatch.
- **Tap** auf ein Fach zum Belegen, Ansehen, Verschieben oder Entfernen – oder **Drag-and-Drop** (lange drücken & ziehen) zum direkten Verschieben, atomaren Tauschen zweier Lacke und Einräumen aus der Leiste *„Nicht eingeräumte Lacke“*.

### Strikt getrennte Wunschliste
- Eigener Bereich für Wunschlacke mit denselben Feldern inkl. Fotos, Preis und **anklickbaren Shop-Links**.
- **„Gekauft → in Sammlung verschieben“**: Überträgt den Lack mit einem Tippen in die Sammlung, setzt das Kaufdatum und fragt direkt optional nach einem freien 3×5-Tray-Fach.

### Barcode-Scanner, Duplikat-Check & Open Beauty Facts
- **On-Device Barcode-Scanner** (`mobile_scanner` / lokales ML Kit) direkt über die Kamera – komplett ohne Cloud-Zwang.
- **Sofortiger Duplikat-Check**: Erkennt beim Scannen sofort, ob der EAN-Code bereits in der Sammlung oder Wunschliste existiert, und zeigt exakt an, **in welchem Tray & Fach** der Lack steht.
- **Optionaler kostenloser Produktvorschlag**: Bei bestehender Internetverbindung schlägt die offene **Open Beauty Facts API** automatisch Marke und Produktname vor. Offline oder bei unbekannten Codes wird einfach der Barcode übernommen und der Rest manuell ergänzt.

### 4 feste Foto-Slots pro Lack
Jeder Lack bietet 4 klar beschriftete Foto-Slots (Kamera oder Galerie, lokal komprimiert gespeichert):
1. **Flasche**
2. **Farbe / Swatch**
3. **Auf den Nägeln**
4. **Freies Foto**

### Komplettes ZIP-Backup & Wiederherstellung
- Exportiert die komplette lokale **SQLite-Datenbank** zusammen mit **allen komprimierten Fotos** als eine einzige `.zip`-Datei über den nativen Android-Teilen-Dialog (`FileProvider` + `Intent.ACTION_SEND`).
- Importiert `.zip`-Backups per Dateimanager (inkl. SQLite-Header-Validierung), ideal für einen reibungslosen Handywechsel.

---

## Datenschutz & Offline-First

- **0 € laufende Kosten**: Keine Abos, keine kostenpflichtigen APIs, kein Backend.
- **100 % lokal**: Datenbank (`sqflite`) und alle Fotos liegen ausschließlich im privaten App-Speicher auf dem Android-Gerät.
- **Kein Tracking, kein Konto**: Funktioniert vollständig im Flugmodus.

---

## Tech-Stack & Projektstruktur

| Bereich | Technologie |
|---|---|
| Framework & UI | Flutter 3.50 (Dart 3.14), Material 3 (`material_ui`), OLED Dark Theme |
| Lokale Datenbank | `sqflite` (SQLite mit Foreign Keys, `UNIQUE`-Tray-Slot-Index & atomaren Transaktionen) |
| Lokale Fotos | `image_picker` + `path_provider` (komprimiert im App-Speicher) |
| Barcode-Scan | `mobile_scanner` (lokales ML Kit) + optionaler `http`-Abruf von Open Beauty Facts |
| Backup & Share | `archive` (ZIP), `file_picker` + nativer Android-`FileProvider` (`MainActivity.kt`) |
| Tests | `flutter_test` + `sqflite_common_ffi` (echte SQLite-Unit- & Widget-Tests) |

```text
lib/
├── main.dart                         # Einstiegspunkt, System-UI & Live-Theme-Steuerung
├── theme/app_theme.dart              # OLED-Schwarz-Theme & 4 Juwelen-Akzentfarben
├── models/                           # NailPolish (inkl. Enums) & PolishTray (3×5)
├── data/                             # SQLite DatabaseHelper & VaultController
├── services/                         # PhotoStorage, OpenBeautyFacts & ZIP BackupService
├── widgets/                          # Swatch, ColorPicker, 4-Foto-Slots, PolishCard, SlotPicker
└── screens/                          # Sammlung, Trays, Wunschliste, Einstellungen, Detail, Form, Scanner
```

---

## Installation & Build

```bash
# 1. Entwicklungsumgebung prüfen
flutter doctor -v

# 2. Pakete laden, statische Analyse & Tests ausführen
flutter pub get
flutter analyze
flutter test

# 3. Im Android-Emulator starten (mit Hot Reload)
android emulator start medium_phone
flutter run

# 4. Fertige Release-APK für Android-Smartphones bauen
flutter build apk --release
# Ausgabe: build/app/outputs/flutter-apk/app-release.apk
```

---

## Lizenz & Entstehung

Dieses Projekt entstand in Zusammenarbeit mit **Google Antigravity (Gemini)** und steht unter der **[MIT-Lizenz](LICENSE)** als Open Source frei zur Verfügung.
