# Quellen für einen vollständigen DSA-4.1-Katalog

Phexens Waage liefert nur frei erfundene Beispielkataloge. Einen Katalog mit den Preisen und Handelsregeln aus DAS SCHWARZE AUGE erstellst du selbst aus deinen eigenen Regelwerken. Diese Datei nennt die Bände, die der Katalog des Projektautors verwendet, was aus welchem Band stammt und wie eine KI daraus Katalogdateien erzeugt.

> **Rechtlicher Hinweis.** Die Regelwerke sind urheberrechtlich geschützte Produkte der Ulisses Spiele GmbH. Erwirb sie rechtmäßig, zum Beispiel als PDF über die offiziellen Vertriebswege von Ulisses, und gib weder die PDFs noch daraus erstellte Kataloge öffentlich weiter. Ein selbst erstellter Katalog ist nur für dich und deine Spielrunde bestimmt. Diese Datei nennt nur Titel, Seitenbereiche und die Art der Angaben, keine Inhalte.

Das Feldformat steht in [KATALOGFORMAT.md](KATALOGFORMAT.md), die Vorlage in [`examples/katalogvorlage.json`](../examples/katalogvorlage.json).

## Übersicht der Bände

Die Spalte **Kürzel** zeigt, wie der Band im Feld `source` des Katalogs zitiert wird. **Bedarf** gibt an, wie wichtig der Band für einen Katalog mit vergleichbarem Umfang ist.

| Band | Kürzel | Ausgabe des Projektkatalogs | Bedarf | Liefert für den Katalog |
| --- | --- | --- | --- | --- |
| Geographia Aventurica | GEO | Regionalband 0 | **Pflicht** | Länder, Orte und Handelszonen (`countries`), Land- und Seegrenzen samt Sperren (`tradeBorders`), Transportaufschläge (`landBps`, `seaBps`), Gefahrensterne (`dangerRule`), Händlerchance (`availabilityRule`), Ausfuhr- und Herstellungsgebiete (`origin`, `localStock` mit `production`), Zölle (`tradeDuties`), örtliche Münzen (`marketCurrencies`) |
| Tabellenheft mit den Meistertabellen | MST | DSA 4.1, 48 Seiten | **Pflicht** | Allgemeine Preisliste einer mittelaventurischen Großstadt (`listPrice`), Qualitätsstufen (`qualities`), Münztabelle (Münzwerte für `silverHundredths`) |
| Aventurisches Arsenal | Arsenal | DSA 4.1 | empfohlen | Waffen, Rüstungen und Ausrüstung mit Preisen, Verbreitung und Herkunft (`origins`, `localStock`, `availabilityRule`) |
| Handelsherr und Kiepenkerl | HKK | Quellenband Q04 | empfohlen | Herstellerpreise (`listPrice` mit passender `basis`), Abgaben (`tradeDuties`), Handelsgüter |
| Wege der Alchimie | ALCH | 2. Auflage 2012 | empfohlen | Alchimika, Laborgerät und Zutaten (`listPrice`, `sourcePrices`, Wirkungspreise mit `offerMeasure`), Preisregister (`pricePages`) |
| Zoo-Botanica Aventurica | ZBA | 3. Auflage 2011 | empfohlen | Pflanzen und tierische Rohstoffe mit Preisen, Mengen und Verbreitung |
| Wege des Schwerts | WdS | DSA 4.1 | empfohlen | Waffentypen für die Waffenanfertigung (`weaponKind`) und ergänzende Waffenpreise |
| Katakomben und Kavernen | KK | Quellenband Q05, 2013 | optional | Einzelne Ausrüstungspreise |
| Die Streitenden Königreiche – Nostria und Andergast | VG1 | Regionalband | optional | Regionale Preise und Ortsangaben für Nostria und Andergast |
| Ritterburgen und Spelunken | RS | Quellenband Q01, 2013 | optional | Keine Katalogdaten nötig; die App setzt die Regel zum Händlersortiment (S. 191) bereits um |
| Aventurien-Karte A3 (DSA 5) | – | – | optional | Nur zur Orientierung bei Lage und Grenzen; liefert keine DSA-4.1-Werte |

**Mindestumfang:** Mit der Geographia Aventurica und dem Tabellenheft entsteht bereits ein funktionsfähiger Katalog mit Geografie, Transport und allgemeinen Preisen. Die empfohlenen Bände erweitern ihn auf den Umfang des Projektkatalogs (rund 1300 Waren in 81 Märkten).

**In der App schon enthalten:** Einige Regeln stecken im Programm und müssen nicht in den Katalog: Feilschen und Verkauf an Großhändler (HKK S. 183–186), Händlersortiment (RS S. 191), Preisfaktoren der Waffenanfertigung (WdS S. 185–189) und die Rechenregel der Gefahrensterne (GEO S. 133–136). Die Zahlen je Zone, Ware und Grenze gehören dagegen in den Katalog.

## Wichtige Seitenbereiche

Die Seitenangaben beziehen sich auf die gedruckten Seitenzahlen der genannten Ausgaben. In PDFs weicht die Seitennummer des Viewers oft ab, etwa um Titelei oder Umschlag.

| Band | Seiten | Thema |
| --- | --- | --- |
| GEO | 131 | Ruhezeiten der Seefahrt (Hinweise an Seerouten) |
| GEO | 133–136 | Handel, Transportaufschläge, Gefahren, Händlerchance, Lieferzeiten, Umland |
| GEO | 141 | Münzen und Geldwechsel |
| MST | 42 | Münztabelle |
| HKK | 183–186 | Feilschen, Begutachtung, Verkauf an Großhändler, Herstellerpreise |
| WdS | 185–189 | Waffenanfertigung |
| RS | 191 | Händlersortiment |

Die Preislisten der übrigen Bände stehen in ihren Ausrüstungs- und Warenkapiteln.

## Ablauf mit einer KI

Die Arbeit gelingt am besten in Etappen. Jede Etappe ergibt einen Teil des Katalogs, der mit `dart run tool/katalog_pruefen.dart` geprüft wird.

1. **PDFs vorbereiten.** Prüfen, ob sich der Text markieren lässt. Gescannte PDFs ohne Textebene zuerst mit einer Texterkennung (OCR) versehen, sonst liest die KI nur Bilder. In den Dateien des Projektautors betraf das Teile der Geographia Aventurica und Wege des Schwerts.
2. **Geografie (GEO).** Länder, Märkte, Handelszonen, Grenzen, Transport- und Gefahrenwerte, Münzen. Ergebnis: `countries`, `tradeBorders`, `routes`, `dangerRule`, `marketCurrencies`.
3. **Allgemeine Preisliste (MST).** Alle Waren mit Listenpreis, Einheit und Qualitätsstufen. Ergebnis: erste Fassung von `goods`.
4. **Fachbände (Arsenal, ALCH, ZBA, HKK, WdS).** Je Kapitel ergänzen: neue Waren anlegen, vorhandene um Herkunft, Verbreitung, Händlerchance und weitere Quellenpreise erweitern. Widersprüchliche Preise als `sourcePrices` mit `disputed` erfassen.
5. **Abgaben (GEO, HKK).** Zölle konkreten Märkten oder Grenzübergängen zuordnen. Was sich nicht beziffern lässt, als offene Abgabe mit Beleg.
6. **Regionalbände (VG1, KK).** Regionale Ergänzungen.
7. **Zusammenführen und prüfen.** Teile zu einer Datei zusammenführen, Kennungen vereinheitlichen, Prüfwerkzeug laufen lassen, in der App importieren und Stichproben gegen das Buch vergleichen.

**Anweisung an die KI je Etappe** (eckige Klammern anpassen):

```text
Du erstellst Daten für den Phexens-Waage-Katalog aus [Band, Kapitel, Seiten].
Maßgeblich sind docs/KATALOGFORMAT.md und examples/katalogvorlage.json.

- Übertrage nur, was die Quelle angibt. Fehlende Werte weglassen, nichts schätzen.
- Jeder Eintrag erhält source mit Kürzel und gedruckter Seite, zum Beispiel
  "GEO S. 134".
- Beträge als ganze Zahlen in Hundertsteln der Katalogwährung [S],
  Faktoren und Sätze in Basispunkten.
- Verwende nur diese Zonen und Markt-ids: [Liste aus Etappe 2].
- Vorhandene Waren-ids beibehalten: [Liste], neue ids kurz, klein, ohne Leerzeichen.
- Gib nur gültiges JSON für das Feld [goods | tradeBorders | tradeDuties …] zurück.
```

Bei großen Kapiteln hilft es, die KI erst eine Liste der Waren mit Seitenzahl erstellen zu lassen und danach in Abschnitten zu übertragen. Das Prüfwerkzeug meldet Waren ohne Preis und fehlende Transportsätze; diese Hinweise zeigen, wo eine Etappe noch Lücken hat.

## Was bewusst nicht übernommen wird

- Keine Texte, Beschreibungen oder Bilder aus den Bänden, nur Zahlen mit Fundstelle.
- Keine Preise, die die Quelle nicht nennt. Lücken bleiben sichtbar, die App zeigt dann „Preis offen“.
- Keine Werte aus DSA-5-Publikationen; der Katalog folgt den Regeln von DSA 4 und 4.1.
