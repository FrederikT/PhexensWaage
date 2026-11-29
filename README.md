<p align="center">
  <img src="assets/banner.jpg" alt="Phexens Waage – Bildmarke mit Waage, Fuchs im W20 und Münzen" width="560">
</p>

<h1 align="center">Phexens Waage</h1>

<p align="center">
  <strong>Das Handelstool für Das Schwarze Auge (DSA 4.1)</strong><br>
  Was kostet ein Seil in Gareth, ein Heiltrank in Al’Anfa oder ein Langschwert, das erst über das Meer der Sieben Winde muss?<br>
  Phexens Waage berechnet Warenpreise in Aventurien nach den Handelsregeln von DSA 4.1 – mit Transport, Zöllen, Händlerchance und Feilschen.
</p>

<p align="center">
  <a href="https://github.com/FrederikT/PhexensWaage/actions/workflows/flutter.yml"><img src="https://github.com/FrederikT/PhexensWaage/actions/workflows/flutter.yml/badge.svg" alt="Tests"></a>
  · Windows und Android · offline · <a href="LICENSE.md">nicht kommerziell</a> · inoffizielles Fanprojekt
</p>

---

## Wofür ist Phexens Waage?

Am Spieltisch kommt die Frage nach Preisen ständig: Die Gruppe will einkaufen, ein Händler bietet etwas an, ein Held möchte Beute verkaufen. Die DSA-4.1-Regelwerke liefern dafür Listenpreise, Herkunftsgebiete, Aufschläge für Land- und Seewege, Gefahren, Zölle und Regeln zum Feilschen – verteilt über viele Bände. Phexens Waage bündelt das in einer App für **Spielleitung und Spielende**: Markt wählen, Ware suchen, Preis ablesen, und bei Bedarf jeden Rechenschritt mit Fundstelle nachschlagen.

## Bilder

<table>
  <tr>
    <td width="50%"><img src="docs/bilder/desktop-hell.jpg" alt="Warenverzeichnis und Warenkarte im hellen Theme"></td>
    <td width="50%"><img src="docs/bilder/desktop-dunkel.jpg" alt="Dieselbe Ansicht im dunklen Theme"></td>
  </tr>
  <tr>
    <td align="center"><em>„Aventurisches Handelsbuch“: Warenliste mit Preisen und Warenkarte</em></td>
    <td align="center"><em>„Münzmeistergilde“: das dunkle Theme</em></td>
  </tr>
</table>

<table>
  <tr>
    <td width="33%"><img src="docs/bilder/handy-liste.jpg" alt="Warenverzeichnis auf dem Handy"></td>
    <td width="33%"><img src="docs/bilder/handy-ware-dunkel.jpg" alt="Warenkarte auf dem Handy im dunklen Theme"></td>
    <td width="33%"><img src="docs/bilder/handy-rechenweg.jpg" alt="Rechenweg mit Formeln und Belegen"></td>
  </tr>
  <tr>
    <td align="center"><em>Android: Warenliste</em></td>
    <td align="center"><em>Warenkarte mit Preissiegel</em></td>
    <td align="center"><em>Rechenweg mit Fundstellen</em></td>
  </tr>
</table>

<p align="center">
  <img src="docs/bilder/feilschen.jpg" alt="Feilschen-Dialog im hellen Theme" width="720"><br>
  <em>Feilschen nach Regelwerk: Erschwernis, Gegenprobe, Begutachtung und Ergebnis der Probe</em>
</p>

Alle Bilder zeigen den mitgelieferten, frei erfundenen Beispielkatalog.

## Was die App kann

- **Marktpreise berechnen** – Preis am Ursprung, Aufschläge je Land- und Seegrenze, Gefahrensterne der Route und Zölle am Weg und am Markt.
- **Handelswege vergleichen** – mehrere Bezugswege mit Preis und Händlerchance, gesperrte Grenzen werden umgangen.
- **Rechenweg nachvollziehen** – jede Formel mit eingesetzten Zahlen und Fundstelle im Regelwerk.
- **Preisstatus erkennen** – ein Siegel zeigt, ob ein Preis berechnet, vorläufig, gesperrt, nur aus der Quelle bekannt oder offen ist.
- **Feilschen** – Einkauf und Verkauf an Großhändler, Erschwernis, Gegenprobe, Begutachtung und optional die 3W20-Probe.
- **Warenkorb** – Einkäufe sammeln, Gesamtangebot verhandeln; beim Marktwechsel wird neu gerechnet.
- **Münzen und Geldwechsel** – Umrechnung in örtliche Münzen, Wechselgebühr als Szenario für die Spielleitung.
- **Waffenanfertigung** – Verbesserungen, Material und Schmiedetechnik für Sonderanfertigungen.
- **Spielleitungswerkzeuge** – Händlersortiment, Umland-Zuschlag, eigener Ursprungspreis und Bestand beim Händler.
- **Zwei Themes** – helles Handelsbuch und dunkle Münzmeistergilde, beide im Stil eines aventurischen Kontorbuchs.
- **Offline und lokal** – kein Konto, kein Server; eigene Kataloge werden als Datei importiert.

## Schnellstart

Phexens Waage ist eine Flutter-App für Windows und Android. Zum Starten aus dem Quellcode:

```sh
flutter pub get
flutter run -d windows
```

Voraussetzungen, Android-Build und Release stehen in [docs/ENTWICKLUNG.md](docs/ENTWICKLUNG.md).

## In fünf Minuten ausprobieren

Die App startet mit dem frei erfundenen Beispielkatalog „Kupferhain“.

1. Nach **Reiseleuchte** suchen und die **Mondglaslaterne** öffnen.
2. **Kupferhain**, **Bernsteinküste** und die Ausführung **Fein** wählen: **26 KM je Stück**. Unter **Rechenweg** stehen Variantenpreis, Landübergang mit 30 % Aufschlag und der Vergleichspreis.
3. **Feilschen** öffnen, eine Erschwernis wählen und das Probenergebnis eintragen.
4. Mit dem Sonne-Mond-Schalter oben zwischen den beiden Themes wechseln.
5. Über **Einstellungen → Katalogpaket importieren** die Datei `examples/nebelfurt.json` laden: **Glutfaserseil** in **Glutbucht**, Ausführung **Fein**, kostet **16,1 KM je Bündel**.

## Eigener Katalog für deine Runde

Die Preise und Regeln aus den DSA-Regelwerken sind urheberrechtlich geschützt und deshalb nicht Teil dieses Projekts. Mit deinen eigenen Büchern kannst du dir einen vollständigen Katalog selbst erstellen, auch mit Hilfe einer KI:

| Datei | Inhalt |
| --- | --- |
| [docs/QUELLEN.md](docs/QUELLEN.md) | Welche DSA-4.1-Bände du brauchst, was aus welchem Band stammt, Ablauf mit einer KI |
| [docs/KATALOGFORMAT.md](docs/KATALOGFORMAT.md) | Jedes Feld des Katalogs, die Rechenregeln und alle Importfehler |
| [examples/katalogvorlage.json](examples/katalogvorlage.json) | Vorlage mit allen Funktionen, frei erfunden |
| `dart run tool/katalog_pruefen.dart mein-katalog.json` | Prüft deinen Katalog vor dem Import |

Ein selbst erstellter Katalog ist nur für dich und deine Spielrunde bestimmt und darf nicht veröffentlicht werden.

## Mitentwickeln

Aufbau des Projekts, Tests, Werkzeuge und der Release-Ablauf stehen in [docs/ENTWICKLUNG.md](docs/ENTWICKLUNG.md). Die Gestaltungsvorgaben beschreiben [Phexens_Waage_Designsystem.md](Phexens_Waage_Designsystem.md) und [DESIGN-REVIEW.md](DESIGN-REVIEW.md).

## Rechtliches

Phexens Waage ist ein inoffizielles, nicht kommerzielles Fanprojekt. Es ist kein Produkt der Ulisses Spiele GmbH und wird von ihr weder geprüft noch unterstützt. Die App enthält keine Grafiken, Logos oder Texte aus offiziellen Publikationen. Regelverweise nennen Band und Seite; Regeln sind in eigenen Worten zusammengefasst.

DAS SCHWARZE AUGE, AVENTURIEN, DERE, MYRANOR, THARUN, UTHURIA, RIESLAND und THE DARK EYE sind eingetragene Marken der Ulisses Spiele GmbH, Waldems. Die Nutzung richtet sich nach der [Fan-Richtlinie von Ulisses Spiele](https://ulisses-spiele.de/fan-richtlinie/).

Der Programmcode und die eigenen Grafiken stehen unter der [PolyForm Noncommercial License 1.0.0](LICENSE.md). Nutzung, Änderung und Weitergabe sind für nicht kommerzielle Zwecke erlaubt. Schriften und Herkunft der Grafiken stehen in [NOTICE.md](NOTICE.md).
