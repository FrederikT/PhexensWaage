# Entwicklung

Alles zum Bauen, Prüfen und Veröffentlichen von Phexens Waage. Die Bedienung beschreibt das [README](../README.md), das Katalogformat [KATALOGFORMAT.md](KATALOGFORMAT.md).

## Voraussetzungen

| Werkzeug | Version | Hinweis |
| --- | --- | --- |
| Flutter | 3.47.9 | Mit dieser Version geprüft; die CI verwendet sie ebenfalls. |
| Windows-Build | Visual Studio mit „Desktopentwicklung mit C++“ | |
| Android-Build | Android SDK 36, JDK 17 oder neuer | Android Studio bringt beides mit. |

## Starten und prüfen

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Für Android ein Gerät oder einen Emulator anschließen und dessen ID aus `flutter devices` an `flutter run -d` übergeben.

Die GitHub-CI (`.github/workflows/flutter.yml`) führt bei jedem Push und Pull Request `flutter pub get --enforce-lockfile`, `flutter analyze` und `flutter test` aus.

## Projektaufbau

| Pfad | Inhalt |
| --- | --- |
| `lib/main.dart` | App, Warenverzeichnis und Warenkarte |
| `lib/trade_theme.dart` | Themes, Farbrollen und Kontorbuch-Bausteine (Seiten, Siegel, Preiszettel, Dialoge) |
| `lib/catalog.dart` | Katalogmodell und Import mit allen Prüfregeln |
| `lib/pricing.dart` | Preisberechnung, Wegrangfolge und Preisstatus |
| `lib/market_money.dart` | Münzen, Abgaben, Geldwechsel und Betragseingabe |
| `lib/bargaining.dart`, `lib/talent_check.dart` | Feilschen und 3W20-Probe |
| `lib/basket.dart` | Warenkorb |
| `lib/weapon_crafting*.dart` | Waffenanfertigung |
| `lib/catalog_store.dart` | Speichern von Katalog, Einstellungen und Warenkorb |
| `examples/` | Frei erfundene Beispielkataloge und die Katalogvorlage |
| `tool/` | Prüf-, Korrektur- und Release-Werkzeuge |
| `docs/` | Dokumentation und README-Bilder |

## Werkzeuge

| Befehl | Zweck |
| --- | --- |
| `dart run tool/katalog_pruefen.dart <katalog.json>` | Prüft ein Katalogpaket mit den Regeln des Imports und meldet Lücken. |
| `dart tool/catalog_correction.dart <paket.json> <korrektur.json> <exportordner>` | Erzeugt aus einer Einzelkorrektur einen neuen Katalog samt Änderungsbeleg. |
| `.\tool\release-bauen.ps1` | Prüft und baut die Release-Artefakte. |
| `.\tool\android-release-schluessel.ps1` | Legt einmalig den Android-Signaturschlüssel an. |
| `python tool/leder_textur.py <ziel.ppm>` | Berechnet die Ledertextur neu. |

### Katalogkorrektur

`tool/catalog_correction.dart` prüft die Ausgangsversion, den bisherigen Feldwert und den neuen Katalog. Der Exportordner enthält `katalog.json` für die Importvorschau und `aenderung.json` mit dem Änderungsbeleg; die Eingabedateien bleiben unverändert. Eine Korrekturdatei enthält `fromVersion`, `version`, `goodId`, `field`, `previous`, `value`, `source` und `reason`. War das Feld bisher leer, ist `previous` ausdrücklich `null`.

## Release

Release in zwei Schritten (PowerShell im Projektordner):

1. Einmalig `.\tool\android-release-schluessel.ps1`. Das Skript fragt ein Passwort ab, legt den Keystore unter `%USERPROFILE%\.phexenswaage` außerhalb des Repositorys an und schreibt `android/key.properties` (von Git ignoriert). Keystore und Passwort sichern: Jedes Update braucht denselben Schlüssel.
2. `.\tool\release-bauen.ps1` prüft Lockfile, Analyse und Tests, baut Windows und Android, verifiziert die APK-Signatur und legt `PhexensWaage-<Version>-windows.zip` und `PhexensWaage-<Version>-android.apk` in `build/release` ab. Mit `-NurWindows` entfällt der Android-Teil; dafür ist kein Schlüssel nötig.

Ohne `android/key.properties` baut Gradle einen unsignierten Release, der sich nicht installieren lässt. Die Datei enthält `storeFile`, `storePassword`, `keyAlias` und `keyPassword`; der Pfad zum Schlüssel ist absolut oder relativ zu `android/`.

Die Skripte suchen Flutter über `FLUTTER_ROOT` oder den `PATH`, das JDK über `JAVA_HOME` oder das JDK von Android Studio und das Android-SDK über `ANDROID_HOME` oder `%LOCALAPPDATA%\Android\Sdk`. Abweichende Pfade lassen sich als Parameter übergeben oder in der von Git ignorierten Datei `tool/werkzeuge.lokal.ps1` setzen, zum Beispiel `$env:FLUTTER_ROOT = 'D:\flutter'`.

## README-Bilder

`test/screenshots_test.dart` erzeugt die Bilder unter `docs/bilder/` aus dem Beispielkatalog. Der Test läuft nur, wenn `PHEX_SCREENSHOTS` gesetzt ist; `FLUTTER_ROOT` muss auf das Flutter-SDK zeigen, damit die Symbole geladen werden.

```powershell
$env:PHEX_SCREENSHOTS = '1'
$env:FLUTTER_ROOT = 'C:\pfad\zu\flutter'
flutter test test/screenshots_test.dart
```

Die erzeugten PNG-Dateien vor dem Commit verkleinern, zum Beispiel mit `ffmpeg -i bild.png -q:v 3 bild.jpg`.

## Prüfumfang

- Automatisierte Tests decken Preisrechnung, Wege, Abgaben, Feilschen, Waffenanfertigung, Katalogimport, Warenkorb, Themewechsel und beide Layoutbreiten ab.
- Auf Android wurde die App bei 360 dp Breite und Schriftfaktor 1,6 in beiden Themes geprüft, unter Windows im Release-Build.
