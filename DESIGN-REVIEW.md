# Phexens Waage · Designstand und weitere Ideen

Stand 19. November 2026. Helles Handelsbuch, dunkle Münzmeistergilde, Buchlayout mit Warenliste und Details auf Windows sowie eigene Detailseite auf Android sind vorhanden. Gemeinsame Buchschriften, Theme-Ressourcen und Bildmarke werden verwendet. Die aktuelle Geräteabnahme steht in [REST-14 der Restaufgabenliste](data/RESTAUFGABEN.md).

## Gestaltungsrichtungen und Umsetzungsbezug

- **Aufgeschlagenes Handelsbuch · Grundlayout umgesetzt.** Auf Windows stehen das Warenregister links und das Warenblatt rechts. Eine schmale Falz trennt beide Seiten. Auf Android öffnet sich das Warenblatt als eigene Seite; der Rückweg führt zum letzten Registereintrag. Preis, Einheit und Bestand bleiben oben sichtbar. Noch offen als Vorschlag: Kategorie-Reiter am Seitenrand für die wichtigsten Filter; heute stehen Favoriten und Marktbeleg als Registerreiter über der Liste. Die vollständige visuelle Abnahme einschließlich Navigation und Fokus gehört zu REST-14.
- **Kontor der Münzmeistergilde · Theme umgesetzt.** Dunkles Leder rahmt eine ruhige Schreibfläche, Messinglinien kennzeichnen aktive Auswahl und Fokus. Die Kopfleiste nutzt Messingknöpfe mit Symbolen und Tooltips. Noch offen als Vorschlag: beschriftete Navigationsschilder mit Waage, Buch und Stadttor sowie ein hellerer Angebotszettel im Feilschen-Dialog mit Startangebot, Rabatt und Endbetrag; der Dialog übernimmt heute nur Farben und Schriften des Themes. Diese Richtung eignet sich besonders für das dunkle Theme.
- **Vorschlag · Marktrolle mit angehefteten Warenzetteln.** Auf Mobilgeräten folgt die Ansicht einer durchgehenden Pergamentrolle. Markt und Suche bleiben als kompakte Kopfzeile zugänglich. Waren erscheinen als kurze Zettel mit Name, Einheit und Preisstatus. Ein aufgeklappter Zettel zeigt Ausführung, Belege und Beschaffungswege. Diese Variante gibt der mobilen Bedienung Vorrang.
- **Vorschlag · Handelsatlas mit Randnotizen.** Die Marktansicht beginnt mit einer schematischen Karte aus belegten Zonen und Übergängen. Land- und Seewege haben unterschiedliche Linien, Sperren ein Torzeichen. In der Randspalte stehen Ware, Preisstatus und Händlerchance. Diese Richtung eignet sich als eigene Beschaffungsansicht, wenn genug Kartendaten geprüft sind.

Für die Freigabe einer Richtung sollten Suchfeld, Auswahl, Preiswarnung und Fokus auf Windows sowie auf einem schmalen Android-Bildschirm lesbar bleiben. Historische Sonderformen der Schrift eignen sich vor allem für Kapiteltitel. Preisziffern, Quellenbelege und Mengeneingaben brauchen eine ruhige Buchschrift.

## Weitere Feature-Ideen

Die folgenden Vorschläge haben keine Freigabe als zusätzliche Abschlussanforderung. Die verbindlichen Restaufgaben stehen in der zentralen Liste.

- **Vorschlag · Handelsjournal je Kampagne.** Vereinbarte Preise, Markt, Händler und Datum als Beleg speichern. Damit lassen sich frühere Käufe nachschlagen, auch nachdem ein Katalog aktualisiert wurde.
- **Vorschlag · Kassenbuch mit Münzbestand.** Das verfügbare Geld je Held oder Gruppe erfassen und beim Bezahlen eine passende Stückelung samt Rückgeld vorschlagen. Bei fehlendem Kurs bleibt ein Betrag zur manuellen Klärung stehen.
- **Vorschlag · Geprägter Kaufbeleg.** Einen abgeschlossenen Einkauf als druckbaren Zettel mit Mengen, Münzen und vereinbartem Preis ausgeben. Der Beleg lässt sich am Spieltisch weitergeben.
- **Vorschlag · Werkstattaufträge.** Reparatur oder Maßarbeit als Auftrag mit Anzahlung, Abholtermin und SL-Notiz führen. Preisregeln greifen, sobald sie für die jeweilige Ware belegt sind.
- **Vorschlag · Marktansicht für die Spielleitung.** Einen Markt mit Händlern, bestätigtem Tagesbestand und eigenen Angeboten vorbereiten. Beim Wechsel zwischen Spieler- und SL-Ansicht bleiben private Notizen verborgen.

Aktualisierung 19.11.2026: [Arbeitsnachweis 0.12.0](data/ARBEITSNACHWEIS_0_12_0.md) mit neuen Daten-/Programmkorrekturen und 25 bestandenen Flutter-Tests. Verbleibende Softwarearbeit hat einen [konkreten Entwicklungsauftrag](data/ENTWICKLUNG_RESTAUFTRAG.md).
