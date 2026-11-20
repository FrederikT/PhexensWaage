# Phexens Waage – Farb- und UI-Designkonzept

Stand 19. November 2026. Die grundlegenden Themes und das Kontorbuch-Layout sind implementiert. Dieses Dokument beschreibt die Gestaltungsvorgaben. Die aktuelle visuelle Abnahme steht unter [REST-14](data/RESTAUFGABEN.md), zusätzliche Vorschläge im [Design-Review](DESIGN-REVIEW.md).


**Zweck:** Designvorgaben für die Umsetzung der Benutzeroberfläche von *Phexens Waage*, einem Handelstool für Das Schwarze Auge (DSA).

**Adressat:** Coding-Agent / UI-Implementierung\
**Status:** Designgrundlage, keine vollständige UI-Spezifikation

> **Wichtig für die Umsetzung:** Die Abschnitte **1–5** definieren die gewünschte Designrichtung und die Ausgangsfarbwerte. Der Abschnitt **6 „Ideen und optionale UI-Elemente“** enthält ausdrücklich **keine verpflichtenden Anforderungen**. Er dient ausschließlich als Inspirationssammlung. Bestehende Funktionen, Datenmodelle oder Ansichten sollen nicht allein aufgrund dieser Ideen verändert oder hinzugefügt werden.

---

## 1. Gestalterische Leitidee

Phexens Waage soll sich wie ein **hochwertiges aventurisches Handelskontor** anfühlen: ein digitales Handelsbuch, in dem Händler Waren, Preise und Handelsgeschäfte verwalten und berechnen.

Die Benutzeroberfläche verbindet **historisch-fantastische Atmosphäre** mit **moderner, effizienter Desktop-Bedienung**.

Die Gestaltung soll dabei:

- warm, handwerklich, hochwertig und glaubwürdig wirken;
- an Pergament, gebundene Kontorbücher, dunkle Tinte, Leder, Metall und historische Handelsgilden erinnern;
- die phexische Symbolik dezent einsetzen, insbesondere **Fuchs, Waage, Münzen, Mond und Sterne**;
- **gedämpftes Türkis** als wiedererkennbaren Phex-Akzent verwenden;
- auch bei umfangreichen Warenlisten, Zahlenkolonnen und Preisberechnungen gut lesbar und funktional bleiben.

**Nicht angestrebt:** eine stark verspielte Fantasy-Spieloberfläche, stark vergilbte oder verschmutzte Texturen, überladene Ornamente, grelle Neonfarben oder ein generisches Business-Dashboard ohne aventurischen Charakter.

Es sind zwei zusammengehörige visuelle Themen vorgesehen:

1. **Light Theme – „Aventurisches Handelsbuch“**: Standard- und Hauptdesign.
2. **Dark Theme – „Münzmeistergilde“**: dunkle, etwas sachlichere und metallischere Variante derselben Produktidentität.

Beide Themen sollen dieselbe Informationsarchitektur und dasselbe Bedienkonzept verwenden. Der Wechsel des Themes darf die Funktionalität nicht verändern.

---

## 2. Light Theme – „Aventurisches Handelsbuch“ (Haupttheme)

### 2.1 Kernidee

Das Light Theme ist von einem **gepflegten, wertvollen Handels- oder Kontorbuch** aus Aventurien inspiriert. Warme Pergamenttöne bilden den Hintergrund, dunkle Tinte sorgt für klare Lesbarkeit. Fein eingesetztes Messing, Lederbraun und gedämpftes Türkis setzen Akzente.

Die Anmutung soll **historisch und hochwertig**, aber **nicht alt, schmutzig oder schwer lesbar** sein.

Leitmotive:

- Warme, helle Pergamentflächen statt reinweißem Hintergrund.
- Dunkle, tintenartige Schrift statt hartem Schwarz.
- Feine Rahmen und Rubrizierungen in Lederbraun und Messing.
- Türkis nur gezielt für Interaktion, Fokus und phexische Erkennungsmerkmale.
- Dezente Gestaltungselemente mit Anmutung von Buchkapiteln oder Kontorblättern.

### 2.2 Farbpalette

| Designrolle | Bezeichnung | HEX | Beabsichtigte Verwendung |
|---|---|---|---|
| Haupthintergrund | Pergament hell | `#F4E9D8` | Grundfläche der Anwendung |
| Sekundärfläche | Pergament dunkel | `#E8D7BD` | Panels, abgesetzte Bereiche, Tabellenköpfe |
| Primärtext | Dunkle Tinte | `#2F241C` | Haupttext, Zahlen, Überschriften |
| Sekundärtext | Tintenbraun | `#5E4C3D` | Nebeninformationen, erklärende Beschriftungen |
| Rahmen / Linien | Lederbraun | `#8B6B47` | Dezente Konturen, Unterteilungen, Zierlinien |
| Metallakzent | Helles Messing | `#B6915F` | Gezielte Highlights und dekorative Elemente |
| Marken- / Interaktionsakzent | Gedämpftes Phex-Türkis | `#3C8F8B` | Aktive Bereiche, Fokus, ausgewählte Akzente |
| Neutraler Metallton | Silbergrau | `#A9A39A` | Unaufdringliche Nebenakzente, ikonische Details |
| Warn- / Negativakzent | Siegelrot / Weinrot | `#8A4A3D` | Warnungen, negative Ergebnisse, ausgewählte Statusindikatoren |

**Hinweis:** Die HEX-Werte sind die gestalterische Ausgangspalette, keine Verpflichtung, jede Farbe ungeprüft als Text- oder Buttonfarbe einzusetzen. Insbesondere Türkis auf Pergament besitzt für kleinen Fließtext nicht automatisch ausreichend Kontrast. Für lesbare Zustände dürfen abgestufte, passend dunklere oder hellere Varianten abgeleitet werden.

### 2.3 Gestaltungscharakter

- Flächen wirken wie **sauberes, fein verarbeitetes Papier**, nicht wie zerknitterte Schatzkarten.
- Rahmen sind dünn und zurückhaltend; stärkere Verzierungen gehören höchstens an prägnante Stellen wie Titel oder Kapitelüberschriften.
- Der Primärtext muss klar und kontrastreich bleiben.
- Die Atmosphäre soll vor allem über Materialanmutung, Farbwahl, Typografie und einzelne Illustrationsakzente entstehen – **nicht auf Kosten der Bedienbarkeit**.

---

## 3. Dark Theme – „Münzmeistergilde“

### 3.1 Kernidee

Das Dark Theme orientiert sich an einem **nächtlichen Kontor, einer wohlhabenden Handelsgilde oder einer historischen Münzmeisterwerkstatt**.

Statt leuchtendem Fantasy-Neon stehen dunkles Leder, Kohlegrau, antikes Messing und gedämpftes Silber im Vordergrund. Türkis bleibt als wiedererkennbares Phex-Merkmal erhalten, wird aber zurückhaltender eingesetzt.

Leitmotive:

- Tiefe, warme dunkle Grundflächen, nicht pechschwarz.
- Dezente Anmutung von Leder, dunklem Holz und Metall.
- Ruhige, sachliche Arbeitsflächen mit gezielten Messingakzenten.
- Gute Lesbarkeit heller Texte und Zahlen.
- Keine grellen Glows, großflächigen Goldverläufe oder übermäßigen Texturen.

### 3.2 Farbpalette

| Designrolle | Bezeichnung | HEX | Beabsichtigte Verwendung |
|---|---|---|---|
| Haupthintergrund | Kohlegrau | `#1C1A19` | Grundfläche der Anwendung |
| Sekundärfläche | Dunkles Braun-Grau | `#2A2623` | Navigation, Bereiche, abgesetzte Hintergründe |
| Karten / Panels | Dunkles Lederbraun | `#332C27` | Karten, Detailansichten, hervorgehobene Panels |
| Primärtext | Helles Silber / Elfenbein | `#E2DDD5` | Haupttext, Zahlen, Überschriften |
| Sekundärtext | Gedämpftes Beige-Silber | `#BCAF9F` | Nebeninformationen, Beschriftungen |
| Metallakzent | Messinggold | `#B48A52` | Akzente, Highlights, ausgewählte dekorative Linien |
| Neutraler Metallton | Gedämpftes Silber | `#A9B0B7` | Icons, Rahmen, Nebenakzente |
| Marken- / Interaktionsakzent | Dunkles Phex-Türkis | `#2F8C87` | Aktive Bereiche, Fokus, ausgewählte Akzente |

**Statusfarben:** Negative Ergebnisse dürfen in einem **gedämpften Rotbraun** gekennzeichnet werden; positive Ergebnisse eher durch **Türkis oder Messing**. Geeignete Statusfarbabstufungen sind bei der Implementierung unter Berücksichtigung des Kontrasts festzulegen. Es ist nicht beabsichtigt, grelles Ampelgrün oder Signalrot als dominierende Themefarben einzuführen.

### 3.3 Gestaltungscharakter

- Eindruck von **wertiger Handwerksarbeit und historischem Vermögen**, nicht von Science-Fiction oder einer Gaming-RGB-Oberfläche.
- Dezente metallische Konturen sind möglich, dürfen aber Tabellen und Formulare nicht optisch überlagern.
- Das Theme wirkt etwas nüchterner und konzentrierter als das Light Theme, bleibt aber erkennbar Teil derselben Anwendung.

---

## 4. Gemeinsame Gestaltungsprinzipien

Diese Prinzipien gelten für beide Themes.

### 4.1 Lesbarkeit und Nutzbarkeit

- **Information vor Dekoration:** Warenlisten, Zahlen, Währungen, Gebühren und Berechnungen haben Vorrang vor Ornamentik.
- Tabellen und Eingabefelder sollen modern, klar und schnell erfassbar bleiben.
- Numerische Werte werden konsistent formatiert; Zahlen- und Preis-Spalten sind sinnvoll ausgerichtet, idealerweise rechtsbündig.
- Aktive, inaktive, fokussierte, ausgewählte und deaktivierte Zustände müssen erkennbar sein.
- Statusinformationen dürfen **nie ausschließlich über Farben** vermittelt werden; Text, Symbole oder Vorzeichen ergänzen die Farben.
- Für normalen Text ist **mindestens WCAG-AA-Kontrast (4,5:1)** anzustreben. Nicht jede Akzentfarbe aus der Ausgangspalette ist dafür als kleine Textfarbe geeignet.
- Dekorative Texturen, wenn überhaupt vorhanden, sollen äußerst subtil bleiben und nicht direkt hinter dichtem Tabellen- oder Fließtext stören.
- Animationen sollen dezent und nicht essenziell für das Verständnis sein.

### 4.2 Konsistente Theme-Tokens

Farben sollten intern über **semantische Design-Tokens / Theme-Ressourcen** verwaltet werden, statt HEX-Werte an vielen Stellen fest einzutragen. Die konkrete technische Umsetzung richtet sich nach dem vorhandenen UI-Stack.

Sinnvolle Token-Rollen sind beispielsweise:

- `BackgroundPrimary`
- `BackgroundSecondary`
- `SurfaceCard`
- `TextPrimary`
- `TextSecondary`
- `BorderDefault`
- `AccentPrimary`
- `AccentMetal`
- `StatusPositive`
- `StatusNegative`
- `FocusRing`
- `SelectionBackground`

Dabei müssen **nicht zwangsläufig alle Tokens neue unterschiedliche Farben** erhalten. Wo keine explizite Farbe vorgegeben ist (beispielsweise Fokus-Hintergrund oder selektierte Zeile), kann der Coding-Agent eine passende, kontrastgeprüfte Ableitung aus der jeweiligen Palette verwenden.

### 4.3 Einheitliche Produktidentität

- Die gleichen Symbole und Komponenten sollen in beiden Themes wiedererkennbar bleiben.
- Das gedämpfte Türkis verbindet beide Themen mit Phex.
- Messing, Pergament, Leder, Silber und Tinte bilden die gemeinsame historische Materialwelt.
- Eine spätere Fuchs-/W20-/Waagen-Bildmarke soll farblich zu beiden Themen passen, ohne dass das UI selbst voller Würfel- oder Fuchsmotive sein muss.

---

## 5. Umsetzung und Abgrenzung

Dieses Dokument definiert **Farbkonzept und allgemeine visuelle Richtung**, aber kein neues Funktions- oder Navigationskonzept.

Für den Coding-Agenten gilt:

1. Die **vorhandene Anwendungsarchitektur, vorhandene Features und bestehende Datenlogik** sind zu respektieren.
2. Das Light Theme „Aventurisches Handelsbuch“ ist die **bevorzugte Standarddarstellung**.
3. Das Dark Theme „Münzmeistergilde“ ist die **alternative Darstellung**.
4. Die Ausgangsfarben aus Abschnitt 2 und 3 sind zu verwenden; für Kontrast, Fokus, Hover, Auswahl und Status dürfen passende abgeleitete Farbtöne ergänzt werden.
5. Das Aussehen soll konsistent und wiederverwendbar über gemeinsame Styles/Ressourcen realisiert werden, nicht durch individuelle Sonderformatierung jeder einzelnen Ansicht.
6. **Der folgende Ideenbereich darf nicht als Implementierungsauftrag interpretiert werden.** Die Ideen sind nur bei separater Beauftragung oder wenn sie organisch zu einer ohnehin umgesetzten Ansicht passen zu berücksichtigen.

---

## 6. Ideen und optionale UI-Elemente (nicht verbindlich)

> **Dieser gesamte Abschnitt ist Inspiration, keine Spezifikation.** Die beschriebenen UI-Muster sind weder verpflichtende Komponenten noch Anforderungen an neue Features oder bestehende Screens.

### 6.1 Buttons

**Light Theme – Handelsbuch**

- Anmutung von dezent beschrifteten Messingplättchen oder sauber auf Pergament gesetzten Bedienelementen.
- Leicht gerundete Ecken, feine Konturen, zurückhaltende Flächen.
- Bei Hover oder Fokus eine subtile Veränderung Richtung Türkis oder Messing.
- Keine stark reliefartigen, schwerfälligen 3D-Buttons.

**Dark Theme – Münzmeistergilde**

- Dunkle Flächen mit feinem metallischem Rand.
- Aktive oder wichtige Aktionen können Türkis- oder Messingakzente tragen.
- Nur sparsame Schatten oder Lichtkanten, keine leuchtenden Neon-Buttons.

### 6.2 Tabellen und Warenlisten

- Gut lesbare, zurückhaltende Zebra-Zeilen sind denkbar.
- Tabellenüberschriften können wie Rubriken eines Kontobuchs wirken.
- Zahlen und Währungsbeträge könnten tabellarische Ziffern nutzen und rechtsbündig ausgerichtet werden.
- Sortierung, Filter und Auswahl sollen in der gewohnten modernen Desktop-Logik bleiben.
- Ein zurückhaltend gestalteter ausgewählter Datensatz passt besser als eine großflächig leuchtende Markierung.

### 6.3 Suchfelder und Filter

- Suchfelder könnten wie sauber umrandete Eintragungsbereiche eines Kontorblatts gestaltet werden.
- Klassisches Lupen-Icon statt eines erklärungsbedürftigen Fantasy-Symbols.
- Fokus klar sichtbar mit einem Türkis-Akzent.
- Filterchips oder kleine Reiter könnten eine historische Registerkarten-Anmutung bekommen.

### 6.4 Warendetails / Detail Cards

**Light Theme:** Ein ausgewähltes Handelsgut könnte als kleine **Waren- oder Karteikarte auf Pergament** dargestellt werden, mit klarer Gliederung und dünnen Trennlinien.

**Dark Theme:** Derselbe Inhalt könnte als **dunkle Gildenkarte oder Kontor-Tafel** erscheinen, mit Messingkonturen und silberner Beschriftung.

Mögliche Inhalte einer solchen Karte, sofern fachlich vorhanden:

- Warenname und Kategorie
- Basispreis und berechneter Preis
- Gewicht und weitere Eigenschaften
- Herkunftsregion oder Markt
- Qualität, Zuschläge und Abschläge
- Quellenangabe / Regelwerksreferenz
- Notizen

### 6.5 Kapiteloptik und Navigation

- Größere Bereiche könnten wie Kapitel in einem Handelsbuch benannt und gestaltet sein, etwa „Warenverzeichnis“, „Zollberechnung“ oder „Handelsjournal“.
- Die Hauptnavigation könnte Register, schmale Trennlinien oder ein dezentes Lederrand-Motiv aufgreifen.
- Prägnante Kapitelüberschriften können eine historische Serifenschrift erhalten; längere Texte und Listen sollten bei gut lesbarer UI-Typografie bleiben.

### 6.6 Dekorative Elemente

- Feine Federzeichnungen für Warengruppen wie Stoffe, Gewürze, Metalle oder Handelswaren.
- Eine kleine Mondsichel oder ein Stern als vereinzeltes Phex-Motiv in Überschriften oder der Titelleiste.
- Subtile, geprägte Linien oder vereinzelte Siegel statt flächendeckender Ornamente.
- Ein kleines türkisfarbenes Auge als wiederkehrendes Markendetail, beispielsweise später im App-Logo.
- Optional eine stärkere Emblem-/Handelsbuch-Ästhetik für Startseite, About-Dialog oder Druck-/Exportansichten als für produktive Datentabellen.

### 6.7 Mögliche Icon-Sprache

Einheitliche, verständliche Line-Icons mit leicht historischer Formensprache:

| Kontext | Mögliche Bildidee |
|---|---|
| Warenkatalog | Kiste, Handelsbündel oder Regal |
| Kalkulation | Historische Balkenwaage |
| Handelsrouten | Karte, Kompass oder Weglinie |
| Zölle / Grenzen | Stadttor, Grenzpfosten oder Siegel |
| Journal | Gebundenes Handelsbuch |
| Export | Versiegeltes Dokument oder Pergamentrolle |
| Gewürze | Beutel oder Amphore |
| Stoffe / Kleidung | Stoffrolle |
| Metalle | Metallbarren |
| Werkzeuge | Hammer oder Zange |

Im Zweifel sollte das Icon **klar verständlich** sein, auch wenn dafür eine weniger fantasievolle Standardmetapher besser geeignet ist.

---

## 7. Kurzfassung für den Coding-Agenten

**Ziel:** Ein konsistentes, hochwertiges, historisch-inspiriertes UI-Theming für *Phexens Waage*.

- **Standardtheme:** „Aventurisches Handelsbuch“ – helles Pergament, dunkle Tinte, dezente Leder-/Messinglinien und gedämpftes Türkis.
- **Dark Theme:** „Münzmeistergilde“ – Kohlegrau, dunkles Leder, helles Silber, Messinggold und dunkles Türkis.
- **Funktionsprinzip:** Moderne, performante und gut lesbare Desktop-UI; die Fantasy-Atmosphäre bleibt zurückhaltend.
- **Technikprinzip:** Semantische, wiederverwendbare Theme-Ressourcen mit ausreichend Kontrast, ohne unnötige Funktionsänderungen.
- **Wichtig:** Abschnitt 6 ist **nur eine Ideensammlung** und soll **nicht eigenständig implementiert** werden.

Aktualisierung 19.11.2026: [Arbeitsnachweis 0.12.0](data/ARBEITSNACHWEIS_0_12_0.md) mit neuen Daten-/Programmkorrekturen und 25 bestandenen Flutter-Tests. Verbleibende Softwarearbeit hat einen [konkreten Entwicklungsauftrag](data/ENTWICKLUNG_RESTAUFTRAG.md).
