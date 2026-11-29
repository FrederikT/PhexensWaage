# Phexens Waage

Deutschsprachiger Flutter-Handelsrechner für Windows und Android. Die App arbeitet lokal und startet mit einem frei erfundenen Beispielkatalog. Weitere Kataloge lassen sich als JSON-Datei importieren.

Das Kontorbuch-Layout kombiniert Pergamentseiten, einen dunklen Ledereinband und die Buchschriften Almendra und Crimson Pro. Die Preisspalte zeigt für die Standardausführung den verfügbaren Preis oder Richtwert samt Bezugsstatus. In den Warendetails stehen unter **Rechenweg** die Formeln mit den eingesetzten Zahlen, Quellen und einzelnen Land- und Seeübergängen. Bei einer gesperrten Verbindung zeigt die Ansicht belegte Sperrübergänge.

Das Repository enthält nur die App und zwei frei erfundene Beispielkataloge. Ein Katalog mit Preisen aus DSA-Publikationen ist nicht Teil des Repositorys und wird nicht veröffentlicht; siehe [Rechtliches](#rechtliches).

## Starten und prüfen

Das Projekt wurde mit Flutter 3.47.9 geprüft.

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Unter Windows benötigt Flutter Visual Studio mit der Workload „Desktopentwicklung mit C++“. Für Android wird Android SDK 36 benötigt. Ein Gerät oder einen Emulator anschließen und dessen ID aus `flutter devices` an `flutter run -d` übergeben.

1. Nach **Reiseleuchte** suchen und die **Mondglaslaterne** öffnen. Auf Android werden Land und Region vor dem Öffnen der Ware gewählt.
2. **Kupferhain**, **Bernsteinküste** und **Fein** auswählen. Der Preis beträgt **26 KM je Stück**. Unter **Rechenweg** stehen der Variantenpreis von 20 KM, ein Landübergang mit 30 % Aufschlag und der Vergleichspreis von 23,4 KM.
3. Über **Einstellungen → Katalogpaket importieren** die Datei `examples/nebelfurt.json` auswählen. Auf Android die Datei zuerst in einem lokalen Ordner wie Downloads ablegen. Danach ist **Glutfaserseil** auffindbar. **Glutbucht** und **Fein** ergeben **16,1 KM je Bündel**.
4. Die App neu starten und die aktive Version sowie die Ortsauswahl prüfen. In den Einstellungen lässt sich der mitgelieferte Beispielkatalog wieder aktivieren.
5. **Feilschen** in den Warendetails oder im Warenkorb öffnen. Der feste aktuelle Preis ist als Referenz vorausgewählt. Jede freiwillige Erschwernis zeigt den Rabatt bei gelungener Probe. Das Ergebnis am Tisch eintragen oder die optionale 3W20-Probe mit MU, IN, CH und TaW auswerten. Bei einem Zwischenpreis, einer Untergrenze oder einem Quellenwert muss die Übernahme ausdrücklich aktiviert werden.
6. Mit dem Sonne-Mond-Schalter in der Titelleiste zwischen **Aventurischem Handelsbuch** und **Münzmeistergilde** wechseln. Die Auswahl bleibt beim nächsten Start erhalten.
7. Eine Ware zum **Warenkorb** hinzufügen und die Region wechseln. Der Warenkorb behält Menge und Ausführung. Preise werden für die neue Region neu berechnet. Dort fehlende Ware bleibt ausgegraut im Korb.

## Eigener Katalog

Die vollständige Beschreibung aller Felder, die Rechenregeln, die Fehlermeldungen und eine Anleitung zum Erstellen mit einer KI stehen in [docs/KATALOGFORMAT.md](docs/KATALOGFORMAT.md). Als Ausgangspunkt dient der frei erfundene Musterkatalog [examples/katalogvorlage.json](examples/katalogvorlage.json), der alle Funktionen verwendet. Vor dem Import prüft

```
dart run tool/katalog_pruefen.dart mein-katalog.json
```

eine Datei mit denselben Regeln wie die App und nennt Fehler und Lücken. Ein Katalog aus eigenen DSA-Büchern ist nur für den privaten Gebrauch bestimmt und darf nicht veröffentlicht werden.

Welche DSA-4.1-Regelwerke für einen vollständigen Katalog nötig sind, was aus welchem Band stammt und wie eine KI daraus in Etappen die Katalogdateien erstellt, beschreibt [docs/QUELLEN.md](docs/QUELLEN.md). Die Bände sind als PDF über die offiziellen Vertriebswege von Ulisses Spiele erhältlich.

## Paketformat im Entwicklungsstand

Die folgenden Absätze fassen das Format knapp zusammen; maßgeblich ist [docs/KATALOGFORMAT.md](docs/KATALOGFORMAT.md).

Regionale Warenbelege können mit `localStock` als `distributed` (regionale Verbreitung) oder `production` (Herstellung oder Ausfuhr) erfasst werden. Bei `distributed` kennzeichnet `marketOffer: true` ein Marktangebot mit offenem Einzelbestand. Ältere Builds zeigen es als regionale Verbreitung. Der aktuelle Importer liest auch den kurzzeitig in Katalog 0.10.0 verwendeten Status `market`. Ein Eintrag in `origins` kann einen Bezug ohne bekannten Preis belegen. `listDivisor` aktiviert am jeweiligen Ursprung eine getrennte Routenschätzung aus dem Listenpreis. Er darf nur verwendet werden, wenn die Quelle die Ableitung für diese Ware trägt. Der errechnete Richtwert bleibt ein unverbindliches Szenario.

Ein optionales `dangerRule` enthält `source` und `stars`. `stars` ordnet jeder betroffenen Zone ihre Sternzahlen zu. Erlaubte Schlüssel sind `allYear`, `spring`, `summer`, `autumn` und `winter`. Der saisonale Wert ersetzt gegebenenfalls den Jahresgrundwert. Die App zählt die Sterne der betretenen Zonen einschließlich Ziel und schlägt je Stern 25 % auf den Preis nach Transport auf. Je Stern sinkt die W20-Schwelle um 1. Bei fehlender Jahreszeit oder ungeklärter Gefahrenlage erscheint der Zwischenpreis. Ältere Pakete mit `dangerZones` behalten ihre Warnhinweise.

Beide Beispiele verwenden JSON in UTF-8. `schemaVersion` beschreibt die Struktur, `version` bezeichnet die Katalogausgabe. `synthetic` steuert die Demo-Kennzeichnung. Märkte haben katalogweit eindeutige IDs. Das optionale Feld `zone` verbindet mehrere Märkte mit derselben Handelszone. Fehlt das Feld, gilt die Markt-ID zugleich als Zonen-ID. `zone: null` kennzeichnet eine offene Zuordnung. Ein Markt kann außerdem `period`, `source`, `marketStatus`, `duties` und eine eigene `currency` führen. Die gerichteten Wege in `routes` verwenden Handelszonen-IDs und geben die Zwischenzonen und Grenzarten in Reihenfolge an.

`baseMinor` und `variantMinor` verwenden Hundertstel der jeweiligen Katalogwährung. Weitere Ursprünge stehen in `origins`, jeweils mit `zone`, `source`, optionalem `baseMinor` und optionalen Einzelpreisen in `variantMinorByQuality`. Faktoren und Transportraten stehen in Basispunkten. `10000` entspricht dem Faktor 1 oder einem Zuschlag von 100 %. Fehlende oder leere Felder `landBps` und `seaBps` bedeuten einen unbekannten Satz. Der Wert `0` bedeutet einen belegten Nullsatz. `minimum` kennzeichnet die aus dem Qualitätsfaktor ermittelte Untergrenze.

Ein Eintrag mit `listPrice` zeigt einen belegten Listenpreis samt Bezugsort. `amountMinor` enthält den Betrag in Hundertsteln und `maximumMinor` bei Bedarf das obere Ende einer Spanne. `minimum: true` kennzeichnet eine Untergrenze, `upperBound: true` eine einzelne Obergrenze und `approximate: true` einen Richtwert. `appliesQuality: true` wendet den Qualitätsfaktor auf den Listenpreis an. Varianten können eigene `attributes`, `source` und `listPrice` angeben. Bei mehreren Merkmalen sind ausschließlich ausdrücklich eingetragene Kombinationen auswählbar. Für einen Preis pro Wirkungsgröße erfasst `offerMeasure` deren `label` und die Kaufeinheit `purchaseUnit`.

`sourcePrices` kann mehrere Beträge mit Beleg und Preisbezug anzeigen. `disputed: true` verlangt abweichende Quellenbeträge und unterdrückt ohne gültige `preferredPrice`-Entscheidung den berechneten Preis. Eine `decisionId` kann den Konflikt mit einem Entscheidungsregister verknüpfen. Warenkörbe bleiben je Katalog und Markt gespeichert. Nach einem Versionswechsel markiert die App bisherige Beträge zur Prüfung.

Optionale `tradeBorders` verbinden zwei Handelszonen in beide Richtungen mit `land` oder `sea`. Eine deklarierte Handelssperre (`closed: true`) gilt auch für vorgegebene Routen. Grenzkanten und vorgegebene Wege können einen `source`-Beleg führen. Die App vergleicht vorgegebene, preislich günstige und bei geeigneten Daten auch Routen mit besserer Händlerchance oder ohne erfasste Gefahrenzonen. Sie unterscheidet einen fehlenden Ursprung, eine Lücke im Grenznetz und eine Verbindung über gesperrte Übergänge. `dangerZones` führt betroffene Zonen und `unassessedDangerZones` ausdrücklich ungeprüfte Zonen.

Mit `localStock` kann ein Paket je Markt oder Handelszone einen belegten Bestand, Nichtbestand oder eine Beschaffungssperre (`procurementBlocked`) samt Fundstelle erfassen. Marktangaben gehen Zonenangaben vor. `availabilityRule` enthält die Ausgangsschwelle auf W20, Abzüge je Grenztyp und den Beleg. Die daraus berechnete Händlerchance steht getrennt vom belegten Bestand. `marketCurrencies` liefert Währungen je Zone und `currency` kann sie für einen einzelnen Markt festlegen. Ein fehlender Münzkurs lässt den Originalbetrag stehen.

Das Asset-Manifest bindet ausschließlich `examples/handelsbuch.json` als Katalog ein. Das zweite Beispiel wird über den Dateidialog importiert. Importierte Pakete landen im lokalen Anwendungsdatenordner. Private Arbeitsdaten gehören in die von Git ignorierten Verzeichnisse `private/`, `data/` und `references/`.

## Katalogkorrektur und Android-Release

Optionale `tradeDuties` führen `label` und `source` sowie entweder einen Betrag je Kaufeinheit in `amountMinor`/`currency` oder einen Prozentsatz in `minimumBps`/`maximumBps` (100 Basispunkte entsprechen 1 %). `maximumMinor` ergänzt einen absoluten Betrag zu einer Spanne. Bei prozentualen Angaben sind beide Grenzen erforderlich. Die Prozentvariante verwendet die Warenpreis-Basis der gewählten Rechnung. Ein Eintrag verweist entweder mit `market` auf einen Markt oder mit `from`, `to` und `type` auf einen gerichteten Übergang. Ohne Betrag und ohne Satz bleibt die Höhe der belegten Abgabe offen. Die Anzeige addiert bekannte Abgaben und zeigt bei einer Spanne deren Gesamtbereich. Geldwechsel ist eine eigene Auswahl im Rechenweg. Der Gebührensatz bleibt bis zur Auswahl offen. Die gewöhnliche Münzumrechnung zeigt den Gegenwert ohne Geldwechsel.

`dart tool/catalog_correction.dart <paket.json> <korrektur.json> <neuer-exportordner>` prüft die Ausgangsversion, den vorherigen Feldwert und den neuen Katalog. Der Export enthält `katalog.json` für die Importvorschau und `aenderung.json` mit dem Änderungsbeleg. Eine Korrekturdatei enthält die Felder `fromVersion`, `version`, `goodId`, `field`, `previous`, `value`, `source` und `reason`. Bei einem bisherigen Leerwert ist `previous` ausdrücklich `null`. Die Eingabedateien bleiben erhalten.

Für die Signatur eines Android-Releases verwendet Gradle die lokale Datei `android/key.properties` mit `storeFile`, `storePassword`, `keyAlias` und `keyPassword`. Der Pfad zum Schlüssel ist absolut oder relativ zu `android/`. Die Konfiguration und der Keystore gehören in die lokale Entwicklungsumgebung.

Release in zwei Schritten (PowerShell im Projektordner):

1. Einmalig `.\tool\android-release-schluessel.ps1` ausführen. Das Skript fragt ein Passwort ab, legt den Keystore unter `%USERPROFILE%\.phexenswaage` außerhalb des Repositorys an und schreibt `android/key.properties`. Keystore und Passwort sichern; alle Updates brauchen denselben Schlüssel.
2. `.\tool\release-bauen.ps1` prüft Lockfile, Analyse und Tests, baut Windows und Android, prüft die APK-Signatur und legt `PhexensWaage-<Version>-windows.zip` und `PhexensWaage-<Version>-android.apk` in `build/release` ab. Mit `-NurWindows` entfällt der Android-Teil.

Die Skripte suchen Flutter über `FLUTTER_ROOT` oder den `PATH`, das JDK über `JAVA_HOME` oder das JDK von Android Studio und das Android-SDK über `ANDROID_HOME` oder `%LOCALAPPDATA%\Android\Sdk`. Abweichende Pfade lassen sich als Parameter übergeben oder in der von Git ignorierten Datei `tool/werkzeuge.lokal.ps1` als Umgebungsvariablen setzen, zum Beispiel `$env:FLUTTER_ROOT = 'D:\flutter'`.

Für Waren mit strittigen Quellenpreisen kann `preferredPrice: true` einen ausdrücklich entschiedenen Listenpreis freigeben. Dazu müssen `disputed: true`, eine `decisionId`, ein `listPrice` und mindestens zwei abweichende `sourcePrices` vorliegen. Der Listenbetrag muss unter den Quellenbeträgen belegt sein. Die Quellenabweichung bleibt sichtbar; ohne Präferenz blockiert sie weiterhin eine feste Rechnung. Ältere Pakete verwenden standardmäßig `preferredPrice: false`.


Für belegte Waffen aktiviert `weaponKind` die separate WdS-Fertigungswahl. Unterstützte Werte sind `blade`, `restrictedBlade`, `melee`, `restrictedMelee`, `bow`, `crossbow`, `throwing` und `throwingKnife`. Die eingeschränkten Typen erlauben keine persönliche Nahkampfwaffe; Wurfmesser erlauben keine persönliche FK-Anpassung. Metallkombinationen werden nur für belegte Metallklingen angeboten. Ohne das optionale Feld bleibt die gewöhnliche Qualitätswahl erhalten. Verbesserungen, Material und Technik verwenden die additive Preisregel aus WdS S. 185–189; Faktoren unter 1 werden multipliziert. Der Rechenweg zeigt die eingesetzten Faktoren und Beträge. Sonderanfertigungen bleiben mit ihrer Auswahl im Warenkorb gespeichert und werden beim Marktwechsel neu berechnet; der Handwerkerbezug bleibt ausdrücklich zu klären.

Schmale Preiszeilen und große Schrift verwenden die volle Zeilenbreite für Betrag und Währungsname. Native Prüfung auf Android mit 360 dp und Schriftfaktor 1,6 in beiden Themes am 20.11.2026.

## Rechtliches

Phexens Waage ist ein inoffizielles, nicht kommerzielles Fanprojekt. Es ist kein Produkt der Ulisses Spiele GmbH und wird von ihr weder geprüft noch unterstützt. Die App enthält keine Grafiken, Logos oder Texte aus offiziellen Publikationen. Regelverweise nennen Band und Seite; Regeln sind in eigenen Worten zusammengefasst.

DAS SCHWARZE AUGE, AVENTURIEN, DERE, MYRANOR, THARUN, UTHURIA, RIESLAND und THE DARK EYE sind eingetragene Marken der Ulisses Spiele GmbH, Waldems. Die Nutzung richtet sich nach der [Fan-Richtlinie von Ulisses Spiele](https://ulisses-spiele.de/fan-richtlinie/).

Der Programmcode und die eigenen Grafiken stehen unter der [PolyForm Noncommercial License 1.0.0](LICENSE.md). Nutzung, Änderung und Weitergabe sind für nicht kommerzielle Zwecke erlaubt. Schriften und Herkunft der Grafiken stehen in [NOTICE.md](NOTICE.md).
