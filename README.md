# Phexens Waage

Deutschsprachiger Flutter-Handelsrechner für Windows und Android. Die App arbeitet lokal und startet mit einem frei erfundenen Beispielkatalog. Weitere Kataloge lassen sich als JSON-Datei importieren.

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
5. **Feilschen** in den Warendetails öffnen. Das Startangebot aus dem Preis ableiten oder selbst eingeben, die freiwillige Erschwernis wählen und das am Tisch erzielte Probenergebnis eintragen. Bei einem Zwischenpreis oder einer Untergrenze muss die Übernahme ausdrücklich aktiviert werden.
6. Mit dem Sonne-Mond-Schalter in der Titelleiste zwischen **Aventurischem Handelsbuch** und **Münzmeistergilde** wechseln. Die Auswahl bleibt beim nächsten Start erhalten.

## Paketformat im Entwicklungsstand

Beide Beispiele verwenden JSON in UTF-8. `schemaVersion` beschreibt die Struktur, `version` bezeichnet die Katalogausgabe. `synthetic` steuert die Demo-Kennzeichnung. Regionen haben katalogweit eindeutige IDs. Die Abschnitte in `routes` geben für jede gerichtete Route die Zwischenregionen und Grenzarten in Reihenfolge an. Für dieselbe Start- und Zielregion sind mehrere unterschiedliche Routen möglich.

`baseMinor` und `variantMinor` verwenden Hundertstel der jeweiligen Katalogwährung. Ein fehlender Basispreis bleibt offen. Faktoren und Transportraten stehen in Basispunkten. `10000` entspricht dem Faktor 1 oder einem Zuschlag von 100 %. `minimum` kennzeichnet die aus dem Qualitätsfaktor ermittelte Untergrenze.

Ein Eintrag mit `listPrice` zeigt einen belegten Listenpreis samt Bezugsort. `amountMinor` enthält den Betrag in Hundertsteln und `maximumMinor` bei Bedarf das obere Ende einer Spanne. `appliesQuality: true` wendet den Qualitätsfaktor auf den Listenpreis an. `sourcePrices` kann mehrere Beträge mit Beleg und Preisbezug anzeigen. `disputed: true` kennzeichnet einen bestätigten Konflikt und unterdrückt den berechneten Preis.

Optionale `tradeBorders` verbinden zwei Regionen in beide Richtungen mit `land` oder `sea`. Eine deklarierte Handelssperre (`closed: true`) gilt auch für vorgegebene Routen. Die App bietet vorgegebene Wege und die günstigsten erfassten Verbindungen insgesamt, zu Land und zur See an. Sie unterscheidet einen fehlenden Ursprung, eine Lücke im Grenznetz und eine Verbindung über gesperrte Übergänge.

Mit `localStock` kann ein Paket je Zielregion einen belegten Bestand oder Nichtbestand samt Fundstelle erfassen. `availabilityRule` enthält die Ausgangsschwelle auf W20, Abzüge je Grenztyp und den Beleg. Die daraus berechnete Händlerchance steht getrennt vom belegten Bestand.

Das Asset-Manifest bindet ausschließlich `examples/handelsbuch.json` als Katalog ein. Das zweite Beispiel wird über den Dateidialog importiert. Importierte Pakete landen im lokalen Anwendungsdatenordner. Private Arbeitsdaten gehören in die von Git ignorierten Verzeichnisse `private/`, `data/` und `references/`.
