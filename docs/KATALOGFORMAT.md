# Katalogformat von Phexens Waage

Diese Referenz beschreibt jedes Feld, das der Katalogimport versteht, und wie die App daraus Preise berechnet. Damit lässt sich ein eigener Katalog von Hand oder mit Hilfe einer KI anlegen.

- **Vorlage:** [`examples/katalogvorlage.json`](../examples/katalogvorlage.json) ist ein frei erfundener Katalog, der alle Funktionen verwendet. Am einfachsten kopierst du sie und ersetzt die Inhalte.
- **Prüfen:** `dart run tool/katalog_pruefen.dart mein-katalog.json` wendet dieselben Regeln an wie der Import und nennt Fehler und Lücken.
- **Laden:** In der App über **Einstellungen → Katalogpaket importieren**.

> **Rechtlicher Hinweis.** Preise, Tabellen und Texte aus Publikationen zu DAS SCHWARZE AUGE sind urheberrechtlich geschützt. Ein Katalog, den du aus deinen eigenen Büchern erstellst, ist nur für deinen privaten Gebrauch und deine Spielrunde bestimmt. Veröffentliche ihn nicht und lade ihn nirgends öffentlich hoch. Dieses Repository enthält deshalb nur frei erfundene Beispielkataloge.

## Inhalt

1. [Grundregeln](#grundregeln)
2. [Aufbau im Überblick](#aufbau-im-überblick)
3. [Katalogkopf](#katalogkopf)
4. [Länder, Märkte und Handelszonen](#länder-märkte-und-handelszonen)
5. [Währungen](#währungen)
6. [Grenzen und Routen](#grenzen-und-routen)
7. [Gefahren](#gefahren)
8. [Zölle und Abgaben](#zölle-und-abgaben)
9. [Waren](#waren)
10. [Updates und ältere Pakete](#updates-und-ältere-pakete)
11. [Preisregister](#preisregister)
12. [So rechnet die App](#so-rechnet-die-app)
13. [Fehlermeldungen beim Import](#fehlermeldungen-beim-import)
14. [Einen Katalog mit einer KI erstellen](#einen-katalog-mit-einer-ki-erstellen)

## Grundregeln

- **Datei:** JSON in UTF-8, höchstens 32 MB. Kommentare sind in JSON nicht erlaubt.
- **Beträge** stehen als ganze Zahlen in Hundertsteln der jeweiligen Währung: `250` bedeutet 2,50. Felder mit Beträgen enden auf `Minor`.
- **Faktoren und Sätze** stehen als ganze Zahlen in Basispunkten: `10000` entspricht dem Faktor 1 oder 100 %, `2500` entspricht 25 %. Felder mit Basispunkten enden auf `Bps`.
- **Zahlen** sind immer ganze, nicht negative Zahlen. `2.5` oder `"250"` werden abgelehnt.
- **Texte** dürfen nicht leer sein. Führende und folgende Leerzeichen werden entfernt.
- **Kennungen** (`id`, Zonen) sind frei wählbare, stabile Texte. Bewährt haben sich kurze Kleinbuchstaben ohne Leerzeichen, etwa `salzhafen`.
- **Belege:** Fast jedes Objekt hat ein Feld `source`. Dort steht die Fundstelle, zum Beispiel `"Musterquelle, S. 7"`. Die App zeigt sie im Rechenweg.
- **Unbekanntes weglassen:** Ein fehlendes optionales Feld bedeutet „unbekannt“, nicht „null“. Für einen belegten Nullwert die Zahl `0` eintragen.

## Aufbau im Überblick

```json
{
  "schemaVersion": 1,
  "name": "Mein Katalog",
  "version": "1.0.0",
  "synthetic": false,
  "countries": [ … ],
  "routes": [ … ],
  "goods": [ … ],

  "marketCurrencies": { … },
  "tradeBorders": [ … ],
  "dangerRule": { … },
  "dangerZones": [ … ],
  "unassessedDangerZones": [ … ],
  "tradeDuties": [ … ],
  "pricePages": [ … ]
}
```

Die Felder oberhalb der Leerzeile sind Pflicht, die übrigen optional.

## Katalogkopf

| Feld | Pflicht | Typ | Bedeutung |
| --- | --- | --- | --- |
| `schemaVersion` | ja | Zahl | Immer `1`. |
| `name` | ja | Text | Anzeigename, erscheint in den Einstellungen und über dem Warenverzeichnis. |
| `version` | ja | Text | Ausgabe des Katalogs, zum Beispiel `"1.2.0"`. Beim Import eines Updates sieht man so, welche Fassung aktiv ist. |
| `synthetic` | ja | `true`/`false` | `true` kennzeichnet einen Beispielkatalog; die App zeigt dann „DEMO“. Eigene Kataloge: `false`. |
| `countries` | ja | Liste, mindestens 1 | Länder mit ihren Märkten. |
| `routes` | ja | Liste, darf leer sein | Vorgegebene Handelsrouten. |
| `goods` | ja | Liste, mindestens 1 | Die Waren. |

## Länder, Märkte und Handelszonen

Die App unterscheidet zwei Ebenen:

- **Märkte** (`regions`) sind die Orte, die man in der App auswählt.
- **Handelszonen** sind die Gebiete, zwischen denen Waren transportiert werden. Mehrere Märkte können in derselben Zone liegen; ein Wechsel innerhalb einer Zone kostet keinen Transport.

```json
"countries": [
  {
    "name": "Nordmark",
    "regions": [
      { "id": "eschenhain", "name": "Eschenhain", "zone": "nord", "source": "Musterquelle, S. 1" },
      { "id": "birkenfurt", "name": "Birkenfurt", "zone": "nord" }
    ]
  }
]
```

**Land**

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `name` | ja | Name des Landes, im Katalog eindeutig. |
| `regions` | ja | Liste der Märkte, mindestens einer. |

**Markt**

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `id` | ja | Kennung des Marktes, im ganzen Katalog eindeutig. |
| `name` | ja | Anzeigename. |
| `zone` | nein | Kennung der Handelszone. Fehlt das Feld, ist die Markt-`id` zugleich die Zone. `null` bedeutet „Zone ungeklärt“; dort gibt es keine Wegberechnung. |
| `period` | nein | Zeitstand der Angaben, zum Beispiel „Stand Jahr 100“. |
| `marketStatus` | nein | Hinweis zur Marktgröße oder -art. |
| `duties` | nein | Freitext zu örtlichen Abgaben, nur zur Anzeige. Bezifferte Abgaben gehören in [`tradeDuties`](#zölle-und-abgaben). |
| `source` | nein | Beleg für den Ort. |
| `currency` | nein | Eigene Münzen dieses Marktes, siehe [Währungen](#währungen). Hat Vorrang vor der Zonenwährung. |

Alle Stellen, die eine Zone erwarten (`routes`, `tradeBorders`, `origin`, Gefahren …), müssen eine Zone verwenden, die bei mindestens einem Markt vorkommt.

## Währungen

Jede Ware hat eine **Katalogwährung** (`currency` der Ware). Für die Umrechnung in örtliche Münzen kennt die App diese Kürzel:

| Kürzel | Wert in Hundertstel Silber |
| --- | --- |
| `D` | 1000 |
| `S`, `ST` | 100 |
| `H` | 10 |
| `K` | 1 |

Andere Kürzel sind erlaubt; die App zeigt dann den Originalbetrag ohne Umrechnung.

Örtliche Münzen werden je Zone in `marketCurrencies` oder je Markt in `currency` angegeben:

```json
"marketCurrencies": {
  "nord": {
    "source": "Musterquelle, S. 2",
    "coins": [
      { "name": "Silbertaler", "silverHundredths": 100 },
      { "name": "Kupferling", "silverHundredths": 1 }
    ]
  }
}
```

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `source` | ja | Beleg für die Münzwerte. |
| `coins` | ja, mindestens 1 | Münzen mit eindeutigem `name`. |
| `coins[].silverHundredths` | nein | Wert einer Münze in Hundertstel Silber, mindestens 1. Ohne Wert erscheint die Münze, wird aber nicht umgerechnet. |

In der App wählt man je Markt „Automatisch“, „Quellwährung“ oder eine bestimmte Münze.

## Grenzen und Routen

### Grenzen (`tradeBorders`)

Eine Grenze verbindet zwei Zonen in **beide Richtungen** über Land oder See. Aus allen Grenzen bildet die App ein Netz und sucht darin Wege.

```json
"tradeBorders": [
  { "from": "nord", "to": "kueste", "type": "sea", "source": "Musterquelle, S. 3" },
  { "from": "nord", "to": "hoch", "type": "land", "closed": true, "source": "Musterquelle, S. 4" }
]
```

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `from`, `to` | ja | Zwei verschiedene Zonen. |
| `type` | ja | `"land"` oder `"sea"`. |
| `closed` | nein | `true` sperrt den Übergang, auch für vorgegebene Routen. |
| `source` | nein | Beleg. |

Pro Zonenpaar und Grenzart ist nur ein Eintrag erlaubt.

### Routen (`routes`)

Eine Route gibt einen bestimmten Weg in **einer Richtung** vor, zum Beispiel einen belegten Handelsweg. Die App bietet vorgegebene Routen und zusätzlich die günstigsten Wege aus dem Grenznetz an.

```json
"routes": [
  { "from": "nord", "to": "hoch", "via": ["kueste"], "legs": ["sea", "land"], "source": "Musterquelle, S. 3" }
]
```

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `from`, `to` | ja | Start- und Zielzone. |
| `via` | ja, darf leer sein | Zwischenzonen in Reihenfolge. Keine Zone darf doppelt vorkommen. |
| `legs` | ja | Art jedes Abschnitts, `"land"` oder `"sea"`. Genau ein Eintrag mehr als `via`. |
| `source` | nein | Beleg; gilt auch für die einzelnen Übergänge der Route. |

Jeder Abschnitt einer Route gilt zugleich als offene Grenze, falls keine Grenze dafür eingetragen ist.

## Gefahren

### Gefahrensterne (`dangerRule`)

Gefahrensterne erhöhen den Preis nach dem Transport um 25 % je Stern und senken die Händlerchance um 1 Punkt je Stern.

```json
"dangerRule": {
  "source": "Musterquelle, S. 5",
  "stars": { "hoch": { "allYear": 1, "winter": 2 } }
}
```

- Schlüssel unter `stars` sind Zonen; Werte sind Objekte mit `allYear`, `spring`, `summer`, `autumn` und `winter`.
- Ein Jahreszeitenwert ersetzt `allYear` in dieser Jahreszeit.
- Gezählt werden die Sterne aller betretenen Zonen einschließlich des Ziels. Beim Kauf innerhalb der Ursprungszone fallen keine Sterne an.
- Hat eine Zone eigene Jahreszeitenwerte und ist in der App keine Jahreszeit gewählt, bleibt der Gefahrenzuschlag offen. Die App zeigt dann einen **Zwischenpreis vor Gefahr** mit Warnhinweis.

### Gefahrenzonen ohne Zahlen

| Feld | Bedeutung |
| --- | --- |
| `dangerZones` | Zonen mit bekannter, aber nicht bezifferter Gefahr. Preise über diese Zonen erscheinen als Zwischenpreis. |
| `unassessedDangerZones` | Zonen, deren Gefahrenlage noch nicht geprüft wurde. Ebenfalls Zwischenpreis. |

## Zölle und Abgaben

`tradeDuties` beziffert Abgaben entweder **an einem Markt** oder **an einem Grenzübergang in einer Richtung**.

```json
"tradeDuties": [
  { "label": "Hafenzoll", "source": "Musterquelle, S. 6", "currency": "S", "amountMinor": 50,
    "from": "nord", "to": "kueste", "type": "sea" },
  { "label": "Marktabgabe", "source": "Musterquelle, S. 6", "market": "eschenhain",
    "minimumBps": 200, "maximumBps": 500 }
]
```

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `label` | ja | Name der Abgabe. |
| `source` | ja | Beleg. |
| `market` | eins von beiden | Markt-`id`, an dem die Abgabe anfällt. |
| `from`, `to`, `type` | eins von beiden | Gerichteter Übergang. Es muss eine offene Grenze dieser Art zwischen den Zonen geben. |
| `amountMinor` | nein | Fester Betrag je Kaufeinheit, in Hundertsteln von `currency`. |
| `maximumMinor` | nein | Obergrenze einer Betragsspanne; mindestens `amountMinor`. |
| `currency` | bei Beträgen und offenen Abgaben | Kürzel der Abgabenwährung, siehe [Währungen](#währungen). |
| `minimumBps`, `maximumBps` | nein | Prozentspanne vom Warenpreis; beide angeben, `maximumBps` ≥ `minimumBps`. Nicht zusammen mit einem Betrag. |

Eine Abgabe ohne Betrag und ohne Satz gilt als **belegt, aber offen**. Die App zeigt dann „Preis vor offenen Abgaben“. Abgaben fließen in die Rangfolge der Handelswege ein.

## Waren

```json
{
  "id": "seil",
  "name": "Hanfseil",
  "aliases": ["Tau"],
  "category": "Reisebedarf",
  "section": "Ausrüstung",
  "unit": "10 Schritt",
  "currency": "S",
  "origin": "nord",
  "baseMinor": 200,
  "landBps": 2000,
  "seaBps": 1000,
  "source": "Musterquelle, S. 7",
  "qualities": [
    { "name": "Einfach", "factorBps": 8000 },
    { "name": "Standard", "factorBps": 10000 },
    { "name": "Meisterlich", "factorBps": 30000, "minimum": true }
  ]
}
```

### Grundfelder

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `id` | ja | Eindeutige Kennung der Ware. Warenkorb und Favoriten merken sich diese Kennung; bei Updates nicht ändern. |
| `name` | ja | Anzeigename. |
| `aliases` | ja, darf leer sein | Weitere Suchbegriffe. |
| `category` | ja | Warengruppe, zugleich Filter in der App. |
| `section` | nein | Übergeordneter Bereich; erscheint als eigener Filter „Bereich“. |
| `unit` | ja | Verkaufseinheit, zum Beispiel „Stück“ oder „Sack“. |
| `currency` | ja | Katalogwährung der Preise dieser Ware. |
| `source` | ja | Hauptbeleg. |
| `qualities` | ja, mindestens 1 | Ausführungen, siehe unten. |
| `purchaseNote` | nein | Hinweis, der in der Warenkarte erscheint. |
| `notForSale` | nein | `true`: laut Quelle unverkäuflich. Feilschen und Warenkorb sind dann gesperrt. |

### Preis am Ursprung und Transport

| Feld | Bedeutung |
| --- | --- |
| `origin` | Zone, in der die Ware hergestellt oder bezogen wird. |
| `baseMinor` | Preis am Ursprung für die Standardausführung. Fehlt er, bleibt der Ursprungspreis offen. |
| `landBps` | Aufschlag je überquerter Landgrenze, zum Beispiel `2000` für 20 %. |
| `seaBps` | Aufschlag je überquerter Seegrenze. Fehlt ein Satz, bleiben Wege über diese Grenzart ohne Preis. `0` ist ein belegter Nullsatz. |
| `origins` | Weitere Ursprungszonen, siehe unten. |

**Weitere Ursprünge** (`origins`): Jede Zone darf nur einmal vorkommen, auch nicht doppelt mit `origin`.

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `zone` | ja | Ursprungszone. |
| `source` | ja | Beleg. |
| `baseMinor` | nein | Preis am Ursprung. Ohne Betrag ist nur die Herkunft belegt; in der App kann die Spielleitung dann einen eigenen Ursprungspreis eintragen. |
| `variantMinorByQuality` | nein | Konkrete Preise je Ausführung, Schlüssel sind Ausführungsnamen. |
| `listDivisor` | nein | Ganze Zahl ab 2. Erlaubt eine grobe **Routenschätzung** aus dem Listenpreis: Listenpreis ÷ Teiler am Ursprung, dann Transport. Nur verwenden, wenn die Quelle eine solche Ableitung trägt. |

### Ausführungen (`qualities`)

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `name` | ja | Name, je Ware eindeutig. |
| `factorBps` | ja | Qualitätsfaktor, mindestens 1. `10000` ist Standard. |
| `variantMinor` | nein | Konkreter Preis am Ursprung für diese Ausführung. Hat Vorrang vor `baseMinor × factorBps`; die App zeigt den Faktorpreis dann als Vergleich. |
| `minimum` | nein | `true`: Der Faktorpreis ist nur eine Untergrenze („ab …“). |
| `attributes` | nein | Merkmale wie `{ "Stoff": "Wolle", "Futter": "ohne" }`. Alle Ausführungen einer Ware brauchen dieselben Merkmalsnamen, jede Kombination darf nur einmal vorkommen. Die App zeigt dann je Merkmal eine eigene Auswahl. |
| `source` | nein | Beleg für diese Ausführung. |
| `listPrice` | nein | Eigener Listenpreis dieser Ausführung, Aufbau wie unten. |

Als Standardausführung gilt die erste mit Faktor `10000`, ohne `variantMinor` und ohne `minimum`; gibt es keine, die erste in der Liste.

### Listenpreis (`listPrice`)

Ein Listenpreis ist ein belegter Preis an einem bestimmten Ort, ohne Ursprung und Transport. Er wird angezeigt, wenn sich kein Preis aus dem Ursprung berechnen lässt.

| Feld | Pflicht | Bedeutung |
| --- | --- | --- |
| `amountMinor` | ja | Betrag. |
| `basis` | ja | Preisbezug, zum Beispiel „Eschenhain, Händlerpreis“. |
| `maximumMinor` | nein | Obergrenze einer Spanne; mindestens `amountMinor`. |
| `minimum` | nein | `true`: „ab …“. Nicht zusammen mit `upperBound` oder `maximumMinor`. |
| `upperBound` | nein | `true`: „bis zu …“. Nicht zusammen mit `minimum` oder `maximumMinor`. |
| `approximate` | nein | `true`: „ca. …“. |
| `appliesQuality` | nein | `true`: Der Qualitätsfaktor der gewählten Ausführung wird angewendet. |

### Mehrere Quellen und Streitfälle

| Feld | Bedeutung |
| --- | --- |
| `sourcePrices` | Liste weiterer Quellenpreise mit `amountMinor`, `source` und `basis`. Ohne anderen Preis werden sie gleichrangig angezeigt. |
| `disputed` | `true`: Die Quellen widersprechen sich. Verlangt mindestens zwei verschiedene Beträge in `sourcePrices`. Ohne Entscheidung wird kein fester Preis berechnet. |
| `decisionId` | Kennung einer eigenen Entscheidung, zum Beispiel aus einer Notizliste. |
| `preferredPrice` | `true`: Ein entschiedener Preis gilt. Verlangt `disputed`, `decisionId` und einen `listPrice`, dessen Betrag unter den `sourcePrices` vorkommt. Die abweichenden Quellen bleiben im Rechenweg sichtbar. |

### Verfügbarkeit

**Belegter Bestand** (`localStock`): Schlüssel sind Markt-`id`s oder Zonen; Angaben zu einem Markt haben Vorrang vor seiner Zone.

```json
"localStock": {
  "eschenhain": { "status": "regular", "source": "Musterquelle, S. 8" },
  "salzhafen": { "status": "rare", "priceFactorBps": 15000, "source": "Musterquelle, S. 14" }
}
```

| `status` | Anzeige |
| --- | --- |
| `regular` | Regulär erhältlich |
| `rare` | Selten erhältlich |
| `distributed` | Regional verbreitet, Bestand unbekannt. Mit `"marketOffer": true`: Marktangebot belegt, Bestand offen |
| `production` | Herstellung oder Ausfuhr belegt, Bestand offen |
| `unavailable` | Am Ziel nicht erhältlich |
| `outOfStock` | Am Ziel kein Bestand belegt |
| `procurementBlocked` | Beschaffung gesperrt; Feilschen und Warenkorb sind gesperrt |

Statt `status` ist auch `"available": true` oder `false` erlaubt (regulär bzw. kein Bestand). `priceFactorBps` beschreibt ein bedingtes Angebot eines spezialisierten Händlers: Listenpreis × Faktor. Das setzt einen exakten Listenpreis voraus, ohne Spanne, Grenze oder „ca.“.

**Händlerchance** (`availabilityRule`): Wahrscheinlichkeit, dass ein Händler die Ware führt, als W20-Schwelle.

| Feld | Bedeutung |
| --- | --- |
| `base` | Ausgangsschwelle auf W20. |
| `landPenalty` | Abzug je Landgrenze des Weges. |
| `seaPenalty` | Abzug je Seegrenze. |
| `source` | Beleg. |

### Sonderfelder

| Feld | Bedeutung |
| --- | --- |
| `offerMeasure` | Preis je Wirkungsgröße, zum Beispiel je Heilpunkt. Objekt mit `label` (Wirkungsgröße) und `purchaseUnit` (Kaufeinheit). Verlangt einen `listPrice`; in der App trägt man die gewünschte Wirkung ein. |
| `weaponKind` | Aktiviert die Waffenanfertigung mit Verbesserungen, Material und Technik nach WdS S. 185–189. Werte: `blade`, `restrictedBlade`, `melee`, `restrictedMelee`, `bow`, `crossbow`, `throwing`, `throwingKnife`. Die eingeschränkten Typen erlauben keine persönliche Nahkampfwaffe, Wurfmesser keine persönliche FK-Anpassung. Material und Schmiedetechnik gibt es nur für Klingenwaffen (`blade`, `restrictedBlade`). Ohne das Feld bleibt die gewöhnliche Ausführungswahl. Sonderanfertigungen bleiben im Warenkorb gespeichert und werden beim Marktwechsel neu berechnet. |

## Updates und ältere Pakete

- **Warenkorb und Favoriten** werden je Katalog und Markt gespeichert. Nach dem Import einer neuen Katalogversion markiert die App die bisherigen Beträge im Warenkorb zur Prüfung. Deshalb Waren-`id`s bei Updates nicht ändern.
- **`localStock` mit `status: "market"`:** Ein kurzzeitig verwendeter Statuswert, der weiter gelesen wird. Neue Kataloge verwenden `"distributed"` mit `"marketOffer": true`.
- **`preferredPrice`** fehlt in älteren Paketen und gilt dann als `false`; ein Streitpreis blockiert dort weiter die feste Rechnung.
- **`dangerZones`** aus älteren Paketen behalten ihre Warnhinweise, auch ohne `dangerRule`. Ohne `dangerRule` zählt dabei auch die Ursprungszone.

## Preisregister

`pricePages` macht Preislisten durchsuchbar (Buchsymbol in der Kopfleiste). Jede Seite hat `source`, `page` (ab 1) und `lines` (mindestens eine nicht leere Zeile).

```json
"pricePages": [
  { "source": "Musterquelle", "page": 7, "lines": ["Hanfseil, 10 Schritt ...... 2 S"] }
]
```

## So rechnet die App

Für einen gewählten Markt, eine Ausführung und einen Weg:

1. **Preis am Ursprung** = `variantMinor` der Ausführung, sonst `baseMinor × factorBps`.
2. **Transport:** × (1 + Anzahl Landgrenzen × `landBps` + Anzahl Seegrenzen × `seaBps`).
3. **Gefahr:** × (1 + Gefahrensterne × 25 %).
4. **Abgaben:** + Abgaben am Weg und am Zielmarkt; Spannen ergeben eine Preisspanne.
5. **Händlerchance:** (`base` − Landgrenzen × `landPenalty` − Seegrenzen × `seaPenalty` − Sterne + Sortimentsmodifikator) × 5 %, begrenzt auf 0 bis 100 %.

Ohne berechenbaren Ursprungspreis zeigt die App den Listenpreis, ein bedingtes Händlerangebot oder die Quellenpreise mit ihrem Bezug. Beträge werden auf Wunsch in örtliche Münzen umgerechnet; der Rechenweg in der Warenkarte zeigt alle Schritte mit Belegen.

**Beispiel aus der Vorlage:** Hanfseil, Ursprung Nordmark (2 S), Ziel Felsgrat im Hochland über Küste: 2 S × (1 + 10 % See + 20 % Land) = 2,60 S. Im Sommer ein Gefahrenstern: × 1,25 = 3,25 S. Dazu Hafenzoll 0,50 S: **3,75 S**. Im Winter zwei Sterne: 3,90 S + 0,50 S = **4,40 S**. Ohne Jahreszeit: Zwischenpreis 2,60 S + 0,50 S = 3,10 S vor Gefahr. Diese Werte prüft `test/katalogvorlage_test.dart`.

## Fehlermeldungen beim Import

| Meldung | Ursache |
| --- | --- |
| Diese Schema-Version wird nicht unterstützt. | `schemaVersion` fehlt oder ist nicht `1`. |
| Ungültige Liste: … | Pflichtliste fehlt, ist keine Liste oder ist leer, wo mindestens ein Eintrag nötig ist. |
| Ein erforderlicher Text fehlt. | Ein Pflichttext fehlt oder ist leer. |
| Ungültiger Preis oder Rechenparameter. | Eine Zahl ist keine ganze, nicht negative Zahl, oder ein Mindestwert (etwa `factorBps` ≥ 1) ist unterschritten. |
| Ungültiger Kennzeichnungswert. | Ein Ja/Nein-Feld ist nicht `true` oder `false`. |
| Handelszone … fehlt im Ortsverzeichnis. | Eine Zone wird verwendet, die bei keinem Markt vorkommt. |
| Doppelter Landesname / Doppelte Regionskennung / Doppelte Warenkennung | Kennungen müssen eindeutig sein. |
| Ungültiger Verlauf einer Handelsroute. | `legs` hat nicht genau einen Eintrag mehr als `via`, eine Zone kommt doppelt vor, oder eine Art ist nicht `land`/`sea`. |
| Ungültige Handelsgrenze. / Doppelte Handelsgrenze. | Gleiche Start- und Zielzone, falsche Art oder doppelter Eintrag. |
| Uneinheitliche Variantenmerkmale / Doppelte Merkmalskombination | Ausführungen haben unterschiedliche Merkmalsnamen oder dieselbe Kombination. |
| Ungültige Listenpreisspanne oder Preisgrenze. | Widersprüchliche Angaben in `listPrice`. |
| Strittiger Preis ohne abweichende Quellenpreise | `disputed` ohne mindestens zwei verschiedene `sourcePrices`. |
| Bevorzugter Streitpreis ohne belegten Listenpreis und Entscheidung | Voraussetzungen für `preferredPrice` fehlen. |
| Doppelter Warenursprung | Eine Zone steht mehrfach in `origin`/`origins`. |
| Bezugswert ohne Listenpreis | `offerMeasure` ohne `listPrice`. |
| Unbekannter Waffentyp | Wert von `weaponKind` nicht in der Liste. |
| Ungültiger Verfügbarkeitsstatus. / Unbekannter Ort oder unbekannte Handelszone im Bestandsbeleg | Falscher `status` oder unbekannter Schlüssel in `localStock`. |
| Eine Abgabe braucht einen bekannten Markt oder einen offenen gerichteten Übergang. | `market` unbekannt, beide Bezugsarten gemischt oder kein offener Übergang dieser Art vorhanden. |
| Ungültige Abgabenspanne. | Betrag und Satz gemischt, Spanne verkehrt herum oder nur eine Prozentgrenze. |
| Ungültige Jahreszeit einer Gefahrenzone. | Schlüssel in `dangerRule.stars` ist nicht `allYear`, `spring`, `summer`, `autumn` oder `winter`. |
| Das Paket überschreitet 32 MB. / ungültiges UTF-8 | Datei zu groß oder falsch kodiert. |

## Einen Katalog mit einer KI erstellen

Welche Regelwerke du brauchst und was aus welchem Band stammt, steht in [QUELLEN.md](QUELLEN.md). Ein großer Katalog entsteht am besten schrittweise. Bewährt hat sich diese Reihenfolge:

1. **Grundlage festlegen:** Welche Bücher, welches Spieljahr, welche Katalogwährung. Diese Angaben gehören in `name` und die `period`-Felder.
2. **Geografie zuerst:** Länder, Märkte und Handelszonen, dann `tradeBorders` mit Land- und Seegrenzen. Ohne Zonen und Grenzen gibt es keine Wegberechnung.
3. **Waren kapitelweise:** Jede Preisliste einzeln in Waren übertragen, mit `listPrice` und Fundstelle. Ursprung, `baseMinor` und Transportsätze nur eintragen, wenn die Quelle sie hergibt.
4. **Teilkataloge zusammenführen:** Die Teile in einer Datei zusammenführen und auf eindeutige Kennungen achten.
5. **Prüfen:** `dart run tool/katalog_pruefen.dart katalog.json`. Fehlermeldungen beheben, Hinweise sichten.
6. **Importieren** und in der App Stichproben gegen das Buch vergleichen; der Rechenweg zeigt jeden Schritt mit Beleg.
7. **Updates:** `version` erhöhen und `id`s beibehalten. Kleine Korrekturen lassen sich mit `tool/catalog_correction.dart` nachvollziehbar erzeugen (siehe README).

**Vorlage für die Anweisung an die KI** (die Teile in eckigen Klammern anpassen):

```text
Erstelle aus der beigefügten Preisliste [Buch, Kapitel, Seiten] Einträge für den
Phexens-Waage-Katalog. Halte dich exakt an docs/KATALOGFORMAT.md und an den Aufbau
von examples/katalogvorlage.json.

Regeln:
- Beträge als ganze Zahlen in Hundertsteln der Katalogwährung [S]; Faktoren und
  Sätze in Basispunkten (10000 = 100 %).
- Jede Ware braucht id, name, aliases, category, unit, currency, source und
  mindestens eine Ausführung in qualities (Standard: factorBps 10000).
- source nennt Buch und Seite. Nichts erfinden: Was die Quelle nicht angibt,
  bleibt weg. Spannen, „ab“, „bis zu“ und „ca.“ über die Felder von listPrice
  abbilden, nicht als Text.
- basis im listPrice beschreibt Ort und Preisart der Quelle.
- Unterschiedliche Preise derselben Ware in verschiedenen Quellen als
  sourcePrices erfassen und mit disputed kennzeichnen.
- Verwende nur diese Zonen und Markt-ids: [Liste].
- Gib ausschließlich gültiges JSON zurück: eine Liste von Warenobjekten für
  das Feld goods.
```

Danach die Ausgabe mit dem Prüfwerkzeug testen und Fehler zurückgeben, bis der Import gelingt.
