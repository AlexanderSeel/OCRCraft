# OCRCraft aus Trainersicht

[Prüfberichte](./README.md) · [Arbeitsplan](../../plan.md) · [Messreihen](../performance/navigation.md)

## Stand nach Migration 140

Für gemischte Gruppen ab sechs Jahren zeigt der Planer die Auswahl je Phase und schlägt bei Engpässen Ersatz für einzelne Stationen vor. Die offenen Aufgaben stehen in [plan.md](../../plan.md).

- Alle vier Planungswege teilen die Altersauswahl und zeigen Suchergebnisse pro Phase. Der Zähler verlangt bekannten Bestand für einen Aufbau und ausreichende Kapazität. Der Herkunftskatalog muss ein Mindestalter enthalten. Bei offener Obergrenze und begrenztem Schutzprofil bleibt eine Warnung sichtbar. Personal, Wege und parallele Nutzung müssen vor Ort geprüft werden.
- Stationsvorschläge beschränken sich auf den Hauptteil. Der Vergleich nutzt die vorhandene Berechnung für Teamgröße, Rotation und gemeinsamen Materialbedarf. Automatisch vorgeschlagene Alternativen benötigen kein Material und normale Aufsicht. Risiko, Schwierigkeit und Aufprallstufe dürfen nicht zunehmen. Die Auswahl ist schrittweise und garantiert keine optimale Belegung. Ein eigener Speichervorgang bleibt erforderlich.
- In der Administration zeigt der optionale Qualitätsbericht aktive Einträge mit aktueller Inhaltsfreigabe und aktive Einträge mit mindestens einem freigegebenen Bild jeweils getrennt. Der Pflichtfeldanteil bezieht sich auf den Katalog. Eine Bildfreigabe belegt keine fachliche Abnahme der Übung.
- Die Übungsbibliothek hat eigene Prüflisten für Outdoor 6+, Outdoor-Importe und Vereinspläne. Die Listen zeigen bis zu 24 Treffer je Seite. Bei Änderungen am Inhalt prüft der Server, ob eine frühere Freigabe noch gilt.

Trainer können im Trainermodus die tatsächliche Gruppengröße eintragen und die berechneten Aufbauten, den nutzbaren Bestand sowie die direkte und erhöhte Aufsicht vor Ort prüfen. Bei unvollständigen Daten, importierten Plänen und ausstehenden Katalogfreigaben bleibt der manuelle Abgleich offen. Die Eingaben sind auf die geöffnete Ansicht begrenzt. Der [Prüfbogen](../training/field-check.md) unterstützt die gemeinsame Abnahme auf dem Platz.

### Externer KI-Test

Der externe Test verwendete ausschließlich vier synthetische Übungen, eine gemischte Gruppe von acht Personen im Alter von 6 bis 14 Jahren und einen 30-Minuten-Zirkel. Keine Vereinsdaten oder gespeicherten Trainings wurden übertragen. Der erste Aufruf meldete HTTP 400 mit `unsupported_value`. Nach dem Weglassen von `temperature` antwortete der konfigurierte Endpunkt mit HTTP 200 und meldete 1.883 Tokens. Der Trainingsadapter validierte drei Phasen mit insgesamt 30 Minuten und ohne Validierungsmeldung. Die Anbieterzuweisung blieb deaktiviert. Ein Test über eine aktivierte Instanz einschließlich Anmeldung, Speicherung, Wiederherstellung und erneuter Prüfung steht aus.

### Prüfergebnis

Geprüft mit 428 automatisierten Tests, 18 gezielten Chromium-Tests, dem separaten Navigationslauf, TypeScript, ESLint, Architektur- und UI-Prüfung sowie dem Produktionsbuild. Die [Messreihen zur Navigation](../performance/navigation.md#messreihe-nach-migration-140) trennen Seitenaufbau und erste Bedienaktion.

## Ausgangslage der 26 Seiten

Die Tabelle dokumentiert den Befund vor den oben beschriebenen Änderungen. Die Prioritäten beziehen sich auf diesen Prüfzeitpunkt.

Alle 26 Seiten im App Router wurden nach Aufgaben gruppiert. Grundlage sind Quelltext, Browserabläufe, Bildschirmaufnahmen, die schreibgeschützte Bestandsprüfung und Tests der Fachregeln. Die Layoutprüfung umfasst 390, 768 und 1.440 Pixel. Die Prüfung deckt ausgewählte Zustände ab. Bei bestehender Einrichtung führt die Setup-Route zur Anmeldung. Der erste Durchlauf umfasste weder einen externen Anbieter noch die Abnahme vor Ort.

| Seiten | Befund | Nächste Änderung und Abnahmekriterium |
| --- | --- | --- |
| Start, Hilfe, Anmeldung, Einrichtung | Der Start bietet geführte Planung, Vorlage und manuelles Zusammenstellen an. Im leeren Zustand führt eine weitere Schaltfläche ebenfalls zur Planung. | P2 · Letzte Gruppe und letzten Entwurf vorschlagen. Auf gemeinsam genutzten Geräten nur die eigenen Daten anzeigen. Ersteinrichtung separat auf einer leeren Installation testen. |
| Quick Create, Builder | Die geführte Planung zeigt Altersgruppen und darunter weitere Alterskürzel. Im Builder steht dieselbe Entscheidung in anderer Reihenfolge. | P1 · Eine gemeinsame Auswahl für Gruppe und Altersbereich. Ergänzende Grenzwerte nur bei „Gemischt“ aufklappen. Wechsel der Planungsart behält Alter, Ausschlüsse, Ort und Bestand. |
| Trainingsliste, Vorlagen | Bei null Trainings erscheinen vier Ansichtsoptionen und doppelte Einstiege. Die erste Vorlage kann für Erwachsene sein, obwohl eine Kindergruppe geplant wird. | P1 · Leere Liste mit einem Hauptweg, Vorlagen und Import als Nebeneinstiege. Bei bekannter Gruppe zuerst nutzbare Vorlagen mit Grund für jeden nötigen Ersatz zeigen. |
| Detail, Kombination, Trainermodus, Druck | Die Phasenübersicht zeigt geplante und gewünschte Minuten. In Vorschau und Ansichten erschienen technische Formatnamen wie „free“. Die Formatnamen stammen jetzt aus derselben Liste. | P1 · Pro Konflikt eine passende Ersatzstation vorwählen und die Änderung von Zeit, Material, Laufweg und Aufsicht vor Bestätigung zeigen. Im Druck nur die bestätigte Fassung verwenden. |
| Gruppen, Schutzprofile | Voreinstellungen 6–9 und 9–14 überschneiden sich mit neun Jahren. Die bestehenden Profile 7–11 und 12–17 passen nicht durchgehend. | P1 · Fehlende Abdeckung explizit anzeigen. Eine gemischte Gruppe darf durch den Profilwechsel keine Altersgrenze umgehen. Verein muss die Zuordnung bestätigen. |
| Übungen, Neuanlage, Detail, Editor | Ziel und Muskelfilter funktionieren. In der mobilen Bibliothek stehen mehrere Verwaltungsaktionen vor der ersten Übung. Die Bearbeitung zeigt Medien noch vor den Trainingsregeln. | P1 · Direkter Filter „Heute einsetzbar“ mit aktuellem Gruppenprofil. Prüfaufgaben bündeln. Im Editor zuerst offene Pflichtangaben und den Grund der Planungssperre zeigen. |
| Spiele, Spielanlage, Hindernisse | Auf den Karten steht die Altersgrenze. Bei Hindernissen war der Vorgabewert von zwei Metern nicht von einem Messwert zu unterscheiden. Neue Zuweisungen und die vier Vereinsvorschläge führen fehlende Maße jetzt explizit. | P1 · Eigene Vor-Ort-Abnahme mit Datum und Verantwortlichem für den Gerätezustand. Inhaltsfreigabe und dokumentierte Geräteprüfung getrennt ausweisen. |
| Medien, KI-Übungsentwürfe | Die Galerie lud die Bildwarteschlange und den Fortschritt aller Bildserien auch bei geschlossener Sektion. Die Sammelfreigabe für KI-Entwürfe konnte bis zu 1.000 Treffer unabhängig vom aktuellen Filter verarbeiten. | Geändert · Fehlende Bilder und Serien erst bei Aufruf laden. KI-Freigabe auf ausdrücklich ausgewählte Entwürfe der aktuellen Seite begrenzen, höchstens 24. Der Server prüft jeden Vorschlag erneut. P2 · Große Originalbilder erst in der Detailansicht laden und zuvor verkleinerte Vorschauen verwenden. |
| Administration, Benutzer bearbeiten, Outdoor-Varianten | Die Kennzahl „100 %“ für Pflichtfelder kann mit fachlicher Abnahme verwechselt werden. Der historische Outdoor-Bericht verwendet eine andere Grundgesamtheit als die aktiven Importe. | P1 · Pro Kennzahl Datenstand und Bezugsmenge nennen. Getrennte Werte für Pflichtfelder, Fachprüfung, Bildrechte und heutige Nutzbarkeit. Auf schmalen Geräten auch weiter rechts liegende Reiter auffindbar machen. |

## Konkrete P1-Korrekturen

- **Excel.** Das Blatt „Blockplanung“ ergänzt die sieben Spalten der Vereinsvorlage. Die Importvorschau enthält Titel und Programmierung jedes Hauptteils. Geprüft wurden u. a. acht Intervalle mit 30 Sekunden Arbeit, 15 Sekunden Pause und Partnerwechsel, ungültige Werte, geänderte Gruppengröße sowie eine alte Datei ohne Blockblatt. Alter, Ort und Bestand werden aus dem gewählten Zielkontext geprüft. Es fehlt noch ein ausdrücklicher Vergleich mit den Quelldaten, insbesondere für Organisation und Strecken.
- **Freigaben.** Für [vier Vereinsgeräte](../training/club-sheets.md) sind die vorgeschlagenen Untergrenzen 12, 12, 14 und 16 Jahre. Keines ist damit für den 6–9-Plan freigegeben. Bei 22 der 49 Karten liegt die Altersgrenze über dem Gruppenminimum. Neun passen nicht zur Zielgruppe. Einschließlich Fachprüfung sind bei Überschneidungen 43 Karten zu klären. Die Verteilung nach Datum beträgt 17/19, 8/8, 13/16 und 5/6.
- **Katalog.** 1.204 aktive Karten im Verein, 1.184 in der Startdatei. Alle 981 aktiven Importe je Bestand haben Altersvorschlag und Bild. Davon sind 694 für Outdoor vorgeschlagen und 287 für das Studio getrennt. Bei 30 Importen widersprechen sich Muskelquellen, bei 70 unterscheiden sich die Körperregionen der Variante. Die 44 priorisierten Outdoor-Paare sind Ähnlichkeitshinweise. Ohne Variantenvergleich keine weitere Zusammenführung.
- **Medien.** [Sechs neue Einzelbilder](../catalog/outdoor-imports.md#bilder-der-startdatei) ersetzen die fehlenden Zuordnungen nur dort, wo noch keine lokalen Medien existieren. 17 der 1.100 Startmedien sind freigegeben, 1.083 sind Entwürfe. 130 ältere Karten außerhalb der Importe haben in der Startdatei kein Bild. Die 42 abweichenden Prüfsummen im Arbeitsbestand betreffen ausschließlich abgelehnte Medien. Keine automatische Übernahme privater Entwürfe.
- **Export.** Der Standardexport baut auf der mitgelieferten Startdatei auf. Ein abweichender Quellpfad muss einen separaten, kuratierten Bestand enthalten. Vereinsblätter führen zum Abbruch. Benannte Paketdateien müssen Pfad, Status, Anbieter und Prüfsumme erfüllen. Die Arbeitsdatenbank ist keine Veröffentlichungsvorlage.

Die eigene Komponentenbibliothek beibehalten. Die statische Prüfung erfasste 522 Quelldateien, davon 224 im UI-Bereich. 57 wiederkehrende Klassengruppen sind Hinweise für gemeinsame Bausteine. Zuerst Beschreibungstexte und Kartenköpfe zusammenführen. Quick Create, Medien und Builder nach Aufgaben aufteilen. Es gab keine separat gestalteten Rohbuttons und keine offensichtlichen ungenutzten Exporte. Das ist kein Nachweis, dass jeder Altpfad genutzt wird.

### Frühere Testläufe

Architektur- und UI-Prüfung, TypeScript, ESLint, Produktionsbuild und 418 Tests in 115 Dateien bestanden. Der erste Browserlauf bestand 148 von 149 Prüfungen. Die Tastaturprüfung zählte noch fünf Tab-Schritte. Sie prüft nun jedes der sechs Auswahlfelder und anschließend die sichtbare Filteraktion. Alle zehn gezielten Wiederholungen einschließlich der korrigierten Prüfung bestanden. Der vollständige Testlauf ohne konkurrierende Browserlast bestätigte die zuvor unter Last abgebrochenen Datenbanktests.

Nach der Änderung am Medienkatalog und der Übersetzung von Format- und Bildbeschriftungen bestanden der erneute Produktionsbuild und 16 gezielte Chromium-Prüfungen einschließlich Filtererhalt, Bildexport, Kompression, Trainingsdetail, Trainermodus und A4-Druck.

Die 18 gezielten Chromium-Tests umfassten unter anderem die manuelle Änderung mit Abbruch, Übernahme und Rückgängig, die erneute Serverprüfung einer lokalen Alternative, die mobilen Filter, Alterswechsel, den Administrationsbericht und den Erhalt eingeklappter Prüfnotizen. Die Messung und Browserprüfungen liefen mit einer isolierten Datenbank.

---

## Frühere Entscheidungen und Abnahmekriterien

Die folgenden Abschnitte dokumentieren die Entwicklung des Planers vor Migration 140. Zahlen, offene Punkte und technische Grenzen beziehen sich auf den jeweiligen Stand. Für die Abnahme gibt es einen [Aufgabenkatalog für Trainer](#abnahme-mit-trainern).

### Entscheidung

Die vorhandene lokale UI-Schicht weiterverwenden. Der größte Gewinn entsteht, wenn ein Trainer seine Gruppe nur einmal beschreibt, eine passende Einheit erhält und einzelne Stationen ändern kann, ohne die übrige Planung zu verlieren. Die Startseite sollte nach der Aufgabe fragen. Die Entscheidung für lokale Berechnung oder KI gehört zu den Optionen im Planer.

Das Dashboard bietet drei Einstiege in die Planung.

| Einstieg | Erste Eingabe | Erwartetes Ergebnis |
| --- | --- | --- |
| Gruppe und Ziel | Vereinsgruppe oder Alter, Personen, Dauer und Schwerpunkt | Vorschlag mit drei Phasen, Zeitbudget und erkennbaren Varianten für verschiedene Leistungsstände |
| Wiederverwenden | Letzte Einheit oder Vorlage | Wahl zwischen einer Kopie und einer neuen Zusammenstellung mit übernommenen Vorgaben. Änderungen seit der Vorlage vor dem Speichern zeigen. |
| Selbst zusammenstellen | Leere Phasen oder einzelne vorgegebene Übungen | Reihenfolge, Dauer und Pausen selbst bestimmen. Bei Bedarf ausschließlich leere Phasen füllen. |

Der detaillierte Builder erzeugt aus Vorgaben einen Vorschlag. Die manuelle Planung startet unter `/training/builder?planner=manual` mit drei leeren Phasen. Über die Trainingsdetails lässt sich eine Einheit duplizieren. Eine Neuplanung lädt die Rahmenbedingungen und wählt Übungen neu.

### Planerwechsel und manuelle Planung

- „Gruppenwerte übertragen“ zeigt vor der Übernahme die bisherigen und die neuen Werte. Dazu zählen Gruppe, Alter, Levelverteilung, Schutzprofil, Personenzahl, Dauer, Ort, Material, Hindernisse, Organisation und ausgeschlossene Körperbereiche. Die Übertragung bleibt im aktuellen Tab. Bei inkompatiblem Teamformat, nicht verfügbarer Gruppe oder ausstehender lokaler Wiederherstellung ist die Übernahme gesperrt. Der normale Wechsel zwischen den drei Builder-Ansichten erhält die unabhängigen Stände.
- Der manuelle Planer erlaubt bis zu sechs Übungen zum Aufwärmen, acht Übungen in einem Hauptteil und sechs zum Abschluss. Die Suche filtert nach Namen und Material. „Leere Phasen füllen“ verteilt die Restzeit ausschließlich auf unbesetzte Phasen. „Zielzeiten verteilen“ passt alle Übungszeiten ausdrücklich an. Positionswechsel erfolgen innerhalb der fachlich passenden Phase. Die letzten 30 Änderungen lassen sich per Schaltfläche und Tastatur bearbeiten. In Eingabefeldern bleibt das native Rückgängigmachen erhalten.
- „Training prüfen“ verlangt drei belegte Phasen und die exakte Gesamtzeit. Bei Änderungen am Plan oder der Gruppe ist eine neue Prüfung erforderlich. Die lokale Sicherung enthält die manuelle Auswahl und Programmierung. Bei Wiederherstellung wird der passende Katalog neu geladen. Der Server rekonstruiert die Vorschau aus dem aktuellen Bestand und vergleicht beim Speichern den geprüften Stand. Der manuelle Planer verwendet die bestehenden Regeln und Warnstufen.
- Migration 093 ergänzt einen optionalen eindeutigen Schlüssel für Speicherwiederholungen. Die Prüfung umfasst Trainer, Planung, Eingaben, Titel und geprüfte Phasen. Neue Planungen und absichtliche Änderungen lassen sich separat speichern. Ältere Clients ohne Wiederholungsschlüssel erhalten die bisherige Funktion. Bei der KI-Prüfung tragen Fehler zu einzelnen Übungen jetzt Phase und Position.
- Die Vorschau zeigt je Station die hinterlegten Level, Aufsichtsangaben und Materialmengen. Für die Belegung verwenden Vorschau und Validierung dieselbe Berechnung einschließlich manuell gewählter Rotationsgruppen. Bei unterschiedlichen Aufsichtsangaben der Sprachfassungen und des Grundeintrags zählt die strengere Anforderung. Die tatsächliche Personalbesetzung muss vor Ort geprüft werden.
- Die Kandidatenabfrage lädt Outdoor-Angaben jeweils einmal. Zwei ergänzende Datenbankabfragen und eine doppelte Aggregation entfallen. Feste Sortierung der zusammengeführten Texte hält den Vergleich unveränderter Vorschauen stabil. Bei Phasen- und Übungstausch wird auch die geänderte Gesamtplanung geprüft.

### Trainingstag und Übernahme

Vor einer Kopie oder Kombination lädt die Anwendung die aktuellen Regeln, Gruppenvorgaben und die verfügbare Ausrüstung. Sie schlägt das jüngste bekannte Alter und die höchste bekannte Teilnehmerzahl vor. Bei unterschiedlichen Beständen zählt die kleinere deklarierte Menge. Unvereinbare Gruppen, Organisationsformen und Orte werden abgewiesen. Bei älteren Quellen ohne Angaben verwendet die Prüfung ersatzweise 6+ und 16 Personen. Trainer können beide Zahlen ändern. Die Änderung erfordert eine neue Prüfung. Die Neuplanung übernimmt die bestätigten Werte. Bei einer Kombination bleiben die Ausschlüsse beider Quellen wirksam.

Quick Create vergleicht beim Vorlagenwechsel Titel, Gruppe, Alter, Anzahl, Dauer, Ort, Format, Ziele, Körperbereiche und Schwerpunkt vor der Übernahme. Die Gegenüberstellung verwendet denselben Baustein wie der Planerwechsel. Escape und Abbrechen behalten die Eingaben.

Beim Excel-Import sind Gruppe, Größe, Ort, verfügbare Hindernisse und die letzte Übungsdauer prüfbar. Die Vorschau zeigt Ablauf, Material, Kapazität und Warnungen. Fehlende, mehrdeutige oder unzulässige Übungen werden mit Zeilennummer zurückgewiesen. Die letzte Dauer folgt der Gesamtzeit im Blatt oder einer ausdrücklichen Eingabe. Die Datei enthält keine vollständige Blockprogrammierung. Die Importprüfung verwendet die deutschen Katalognamen. Einige serverseitige Meldungen bleiben deutsch.

Der manuelle Hauptteil bietet einen Stationswechsel mit Vergleich von Belegung, Aufsicht, Material und Zeiten. Bei gesperrter Übung bleibt der bisherige Name sichtbar. Die Wahl bevorzugt passende Kapazität und Bewegungsmuster. Die Bestätigung ersetzt eine Zeile und lässt die Minuten unverändert. Die geänderte Gesamtplanung muss erneut geprüft werden.

### Weitere Änderungen

- Auf der Startseite stehen die drei Zugänge und die zuletzt bearbeiteten Trainings vor den Kennzahlen. Bei 390 × 844 px sind die jüngsten Einheiten im ersten Bildschirm erreichbar. Medienprüfung bleibt unter den offenen Aufgaben erreichbar.
- Die Trainingsliste zeigt den Excel-Import als aufklappbare Zeile. Nach einem Fehler öffnet sie sich. Ein erfolgreicher Import führt zur neuen Einheit. Technische Ausnahmen werden nicht mehr als Fehlermeldung im Link weitergereicht.
- Alle drei Planer nutzen denselben Client für Anfragen, Altersangaben, ausgewählte Sprache und das Speichern. Neue Planungen starten mit gemischter Gruppe ab sechs Jahren, 16 Personen und 75 Minuten. Die wählbaren Bereiche sind 6–9, 9–14 und Erwachsene ab 18. Die Grenze 18 ist eine Annahme. Gemischte Gruppen können 6+, 6–14 oder 9+ wählen. Das Feld bleibt für abweichende Altersbereiche, etwa 15–17, bearbeitbar. Gespeicherte Gruppen- und Vorlagenwerte gehen vor. Bei neun Jahren greifen die strengeren Kinderfilter auch für die Jugendgruppe.
- Das gemeinsame Altersfeld meldet unbrauchbare Eingaben am Feld. Die kompakte Planung sichert das Alter. Alle drei Planer verlinken nach dem Speichern direkt zur Einheit. Ein blockierender Fehler in der Vorschau deaktiviert das Speichern. Hinweise bleiben prüfbar.
- Die lokale Speicherung übernimmt die geprüfte Reihenfolge. Der Server rekonstruiert Übungen aus dem aktuell zulässigen Bestand, prüft Phase, Alter, Ausschlüsse, Dauer, Format, Level und Anleitung und berechnet die Blockprogrammierung aus den Eingaben. Bei Abweichungen fordert er eine neue Prüfung an. Alte Aufrufe ohne Vorschau können weiterhin eine neue Einheit erzeugen. Alle drei Planer sichern die Auswahl einschließlich Ersetzungen, Reihenfolge, Level und Zeitangaben. Nach ausdrücklicher Wiederherstellung prüft `POST /api/training/draft/review` die Auswahl mit denselben Regeln wie beim Speichern. Es erfolgt weder ein KI-Aufruf noch ein Datenbankeintrag. Bei Verbindungsfehlern lässt sich die Prüfung wiederholen.
- Gruppeneinstieg und Vorlagenwahl verwenden dieselben Gruppenwerte. Für den direkten Einstieg werden nur aktive Gruppen akzeptiert und lokale Sicherungen je Gruppen-ID getrennt. Die Startvorlagen für neue Kids- und Jugendgruppen verwenden 6–9 und 9–14 Jahre. Ausgeschlossene Körperbereiche haben Vorrang vor Vorlagenzielen. Bestehende Datensätze bleiben unverändert.
- Erstellung, Phasentausch, Übungswechsel, Wiederherstellung und Speicherung prüfen dieselben Kandidaten und Trainerqualifikationen. Während der Anfrage sind Eingaben gesperrt. Nach dem Speichern ist die Speicheraktion für diesen Stand deaktiviert. Auch nach einer verlorenen Antwort kann dieselbe Planung mit ihrem gespeicherten Schlüssel erneut gesendet werden.
- Interne Links zeigen während langsamer Navigation einen kleinen Hinweis mit Ziel und Spinner über der aktuellen Seite. Fehler und Wiederholen bleiben getrennt. Das Verhalten gilt für Linknavigation. Ein Browser-Neuladen ersetzt das Dokument.
- Die KI-Verwaltung legt IDs explizit an und zeigt in der Routing-Übersicht nur einsatzbereite Instanzen. Inaktive Zuweisungen bleiben in der Tabelle sichtbar. Migration 092 übernimmt bestehende Zuweisungen und verlagert die Beziehung zur Instanz in die Schreibtransaktion des Repositorys. DuckDB blockierte zuvor Aktualisierungen der referenzierten Zeile. Primärschlüssel und Wertprüfungen bleiben erhalten. Direkte SQL-Schreibzugriffe außerhalb des Repositorys könnten verwaiste Zuweisungen anlegen. Beim Start wird die Migration auf Datenbanken mit dem bisherigen Schema angewendet.
- Die Browserprüfung nutzt eine statische Datei für den Serverstart. Damit initialisiert sie die Datenbank erst nach dem Anlegen der Testkopie. Der frühere Start über die Dashboard-URL konnte den Migrationsstand einer inzwischen ersetzten Datei zwischenspeichern.

### Rundgang und nächste Änderungen

Ausgangszustand im Produktionsbuild mit isolierter Testkopie, Chromium, 1440 × 900 und 390 × 844 CSS-Pixel. 26 Seitenrouten einschließlich sieben weiterer Admin-Tabzustände ergaben 33 Aufrufe je Breite. Keine gemessene Seite verbreiterte das Dokument. Lokal scrollende Tabellen, geschlossene Bereiche und Dialoge erfordern eigene Tests. Die eingerichtete Testdatenbank leitet den Erststart zur Anmeldung. Das Setup-Formular wurde im Quellcode geprüft. Die Längen sind Momentaufnahmen mit Testbestand. Der Rundgang ersetzt weder die Beobachtung realer Trainer noch eine vollständige Prüfung mit Screenreader.

| Bereich | Beobachtung | Empfehlung |
| --- | --- | --- |
| Dashboard | Ursprünglich fünf Kennzahlen vor den Schnellaktionen, mobil 4.319 px Dokumenthöhe. | Neue Reihenfolge beibehalten. Statistiken und Wartung bei Bedarf laden. Bei leerem Bestand direkt zur ersten Einheit führen. |
| Quick Create | Fünf Schritte, Vorlagen- und Gruppenwahl konkurrieren. Die Zusammenfassung liegt mobil unter dem Formular. | Aktuelle Gruppe, Alter, Dauer und Ziel in einer kurzen Zeile über dem aktiven Schritt zeigen. |
| Builder kompakt, detailliert und manuell | Getrennte Eingaben und Vorschläge bleiben beim Wechsel erhalten. Weitere Ansichten werden bei der ersten Auswahl eingebunden. Vorlagen und KI-Kontext teilen eine Abfrage der letzten 60 Einheiten beim Öffnen. | Den Wechsel mit realen Gruppen erproben. Erweiterte Programmierung und Quellen bei Bedarf öffnen. Eingaben des anderen Planers erhalten. |
| Trainingsliste und Vorlagen | Ansichtsgröße, Summen, Import und Filter verdrängten Ergebnisse. Vereinsvorlagen und Katalogvorlagen haben unterschiedliche Bedeutung. | Letzte Einheit und Suche vor seltenen Werkzeugen priorisieren. Kopie und erneute Generierung in Alltagssprache benennen. |
| Trainingsdetail und Kombinieren | Sechs Kopfaktionen, zahlreiche Einzelaktionen. Eine Einheit mit acht Übungen erreichte mobil 9.262 px. Kombinieren ohne zweite Einheit endet in einer Meldung. | Traineransicht direkt anbieten, weitere Aktionen bündeln. Pro Phase Zeit, Fehler und Sprungmarke sichtbar halten. Bei fehlender zweiter Einheit zur Auswahl einer Vorlage führen. |
| Traineransicht und Druck | Die reduzierte Ansicht und das eigenständige Vereinslayout sind sinnvoll. Im Feld ist das Scrollen zwischen Stationen aufwendig. | Nächste Station, Zeitbudget, einfachere Variante und Material auf einen Blick. Druck weiterhin unabhängig von globalen Farbtokens prüfen. |
| Gruppen und Schutzprofile | Gruppenvorgaben inklusive Erfahrungsverteilung sind vorhanden. Aktive Gruppen führen direkt nach Quick Create. | Aktives Schutzprofil bei jeder Variante und späteren Änderung sichtbar halten. |
| Übungsliste, Detail, Anlage und Bearbeitung | Fünf Kopfaktionen in der Bibliothek. Der Beispiel-Editor war mobil 13.558 px hoch. Ein leeres Bild nimmt in der Liste viel Raum ein. | Primär suchen und auswählen. Medienpflege bündeln. Grunddaten, Durchführung, Sicherheit, Varianten und Medien mit Sprungmarken und Fehlerzahl gliedern. Platzhalter im Kompaktmodus verkleinern. |
| Spiele und neue Spiele | Vorhandene Filter und der gemeinsame Anlageablauf passen. In der Liste fehlen schnell vergleichbare Organisationsmerkmale. | Personen, Platz, Material, Dauer und Spielziel vor langen Beschreibungen zeigen. Nur belegte Daten verwenden. |
| Hindernisse | Übernahme einer Übung steht vor den Ergebnissen. Katalogtyp und reale Station sind leicht zu verwechseln. | Übernahme als sekundäre Aktion öffnen. Vor Ort verfügbare Stationen, Kapazität und Status getrennt vom Katalog darstellen. |
| KI-Übungsentwürfe | Erzeugung und Prüfung teilen sich eine Seite. „Alle freigeben“ ist auch ohne vorherige Einzelprüfung prominent. | Prüfung priorisieren. Vor Sammelaktionen Umfang, fehlende Nachweise und Folgen zeigen. |
| Medien und Outdoor-Varianten | Medienseite mit 27.314 px, Outdoor-Prüfung mit 9.862 px. Generierung, fehlende Bilder und Einzelprüfung laufen nebeneinander. | Eigene Arbeitslisten für fehlend, zu prüfen und abgelehnt. Übungstext und Bild nebeneinander, mobil nacheinander. Nur den sichtbaren Stapel laden. |
| Admin – Übersicht, Datenqualität und Aufgaben | Vollständigkeitsanzeige bezieht sich auf Teilbestände. Die Duplikatliste erreichte 22.220 px. | Bezugsmenge und fachliche Freigabe trennen. Prüfung seitenweise mit Vergleich, Konflikten und Rücksprung zum letzten Eintrag. |
| Admin – Datenbank und Importe | Export, Backup, Wiederherstellung und Rücksetzen liegen dicht beieinander. | Rücksetzen räumlich absetzen. Vor Änderungen Vorschau, Auswirkungen und Sicherungsstand anzeigen. |
| Admin – Benutzer, Profilbearbeitung und Rollen | Mehrere Kontexte auf der Benutzerseite und breite Berechtigungsmatrix. | Eigenes Profil, Vereinszugang und Mitgliederverwaltung trennen. Rollen mobil nach Bereich aufklappen. |
| Admin – Einstellungen | KI-Routing und Suchgewichte bedienen verschiedene Aufgaben. Tabelle mit mindestens 980 px Breite. | Status und Bearbeiten mobil ohne seitliches Suchen erreichbar machen. Aktivierung, Zugang, Modell, Zuweisung und Limit getrennt erklären. |
| Hilfe, Anmeldung und Erststart | Die Hilfe ist nach Bereichen aufgebaut. Das Setup meldet nur einen allgemeinen Fehler. | Drei kurze Hilfswege nach Planungsziel, verknüpfte Feldfehler und klare Trennung von persönlichem Zugang und Vereinscode. |

### Eigene Komponenten und Altcode

Die Komponenten in [ui-components.md](../ui-components.md) und die [Gestaltungsregeln](../design-system.md) bilden die Grundlage. Coral markiert die primäre Aktion. Lime kennzeichnet aktive Zustände. Status immer zusätzlich als Text zeigen. Die rote, schwarze und weiße Druckgestaltung bleibt auf das Vereinsblatt beschränkt.

| Entscheidung | Umsetzung |
| --- | --- |
| Beibehalten | AppShell, AppLink, FormField, buttonClass, choiceButtonClass, Dialog, Disclosure, Card, Alert, EmptyState, Filter und Pagination. Native Eingabefelder und Links behalten ihr gewohntes Tastaturverhalten. |
| Zusammengeführt | FormMessage nutzt Alert. Quick Create bildet Vorlagen nur einmal ab. Der kompakte Planer verwendet die gemeinsame Normalisierung. PlanningAgeField und PlanningAudienceField nutzen FormField. MixedAgeOptions bietet gemeinsame Altersbereiche. PlanningSizeFields vereinheitlicht Teilnehmerzahl und Dauer. PlanningSaveButton und SavedTrainingNotice steuern das Speichern und den Direktlink zur Einheit. |
| Als Nächstes teilen | Weitere Felder für Gruppenrahmen und ein Phasenkopf mit Ist-/Sollzeit und Sprungziel. Gemeinsame Vorschau und Validierungsübersicht behalten. |
| Fachlich getrennt halten | Trainerdurchführung, Druck, Anatomiekarte, Medienprüfung und Rollenmatrix haben andere Bedienanforderungen. Eine universelle Karte mit vielen Schaltern würde hier zusätzliche Fehlerquellen schaffen. |

Der Wartungslauf zählt 483 TypeScript-Dateien, davon 203 unter App und Komponenten einschließlich Tests und Aktionen. 98 längere statische Klassenfolgen kommen in mehreren Dateien vor. Der Bericht zählte zuvor höchstens 30 Gruppen. Er zählt jetzt alle Treffer und zeigt die häufigsten 30. Die Schaltflächenprüfung liest JSX, auch wenn ein Event-Handler vor der Klasse steht. Eine Datei mit direkt gestalteten Buttons bleibt in der Muskelkarte. Die Symbolsuche berücksichtigt Skripte und findet keinen eindeutigen Einzelverweis. Sie ist kein Beweis, dass sämtlicher Code erreichbar ist. Insbesondere das frühere Verdachtsobjekt reconcileStaleMediaCandidates wird vom Wartungsskript verwendet.

Die größten Umbauten betreffen Quick Create, die Medienseite, den detaillierten Builder und das Trainingsdetail. Fachliche Abschnitte mit eigenen Tests herauslösen. Gemeinsame Filter für Generierung, Ersatz, Phasenneuplanung und Speichern durchgängig verwenden. Veraltete Umgebungsvariablen für KI, Links mit mode/source und ältere lokale Sicherungen erst nach einer Kompatibilitätsprüfung entfernen.

### Daten und Performance

Am 20. Dezember 2026 enthielt die Arbeitsdatenbank nach Migration 094 insgesamt 1.435 aktive Einträge, 199 mit ausreichenden Metadaten für die Prüfung „gemischt“ bei flexibler Ortswahl. Der unveränderte Startbestand vor Migration enthält 1.423 bzw. 187 Einträge. 1.236 Einträgen fehlt das Mindestalter, ebenso vielen fehlen Ziele. 1.233 haben kein Bewegungsmuster. Die Mengen überschneiden sich. Drei Gruppen gleicher Namen erfordern eine Einzelentscheidung. Die Suche deckt in beiden Sprachen alle aktiven Übungen ab. Die geprüften Verweise auf Medien, Übersetzungen und Trainingsübungen waren vollständig.

Im Startbestand sind 85 von 105 Medien offen, in der Arbeitsdatenbank 284 von 346. In beiden fehlen bei 20 freigegebenen Medien vollständige Nachweise für Anatomie und Textabgleich. 42 abweichende Dateiprüfsummen in der Arbeitsdatenbank betreffen ausschließlich abgelehnte Referenzen. Die [42 visuell geprüften Fälle](./archive/2026-11-08/README.md) sind ein eigener Prüfauftrag. Es wurde keine fachliche Freigabe erteilt. Der unveränderte Startbestand 091 wird beim ersten Start auf 094 migriert. Der Probeexport aus der Startkopie enthält keine Benutzer und Trainings. Beide Suchindizes sind mit je 1.435 Dokumenten vollständig.

Für die nächste Messung dieselbe Testkopie, Rechte und Bildschirmbreite verwenden. Kalten Dev-Start, warme Navigation und Produktionsbuild trennen. Pro Route Serverantwort, Zeit bis zur ersten bedienbaren Eingabe, Datenmenge und SQL-Zeit erfassen. Der kompakte Einstieg lädt keine Quelltrainings mehr. Neun Dashboard-Abfragen laufen nacheinander. Die Medien- und Qualitätsseiten erzeugen lange Listen. Dashboard und Medienlisten getrennt messen und begrenzen. Vor und nach jedem Schritt denselben Ablauf messen. Der Ladehinweis allein belegt keinen Zeitgewinn.

### Fachprüfung und Outdoor-Abdeckung

Unter „Fachprüfung“ auf der Übungsdetailseite dokumentieren Trainer die geprüften Bereiche, ihre Entscheidung und eine Begründung. Eine Freigabe erfordert alle vier Bereiche. Der Server speichert die Entscheidung mit Zeitpunkt, Person und Prüfsumme des Grundeintrags und der zugehörigen Daten aus 21 Tabellen als eigenes Ereignis. Eine geänderte Fassung wird zur erneuten Prüfung gekennzeichnet. Bei einer zwischenzeitlichen Entscheidung in einem anderen Tab muss der Eintrag neu geladen werden.

Die [zwölf Outdoor-Vorschläge für 6+](../outdoor-six.md) benötigen eine aktuelle positive Entscheidung. Nacharbeit und geänderte Fassungen sperren auch bisherige individuell geprüfte Einträge für neue Planungen, Kopien und Kombinationen. Ungesichtete Altbestände behalten ihre bisherigen Filter. Der Startdatenexport bricht bei nachgeprüften gesperrten Inhalten ab. Er entfernt private Prüfereignisse und baut beide Suchindizes neu auf. Bilder, Videos und Trainingstag bleiben gesonderte Prüfungen. Alle simulierten Freigaben fanden auf Kopien statt.

`npm run data:audit-startup` vergleicht unter `outdoorCoverage` die Outdoor-Kandidaten für DE und EN mit den Standardregeln und den erfassten Mengen für eine Station. Beide Bestände liefern derzeit dieselbe freigegebene bzw. nach den Altregeln verfügbare Auswahl. In der Arbeitsdatenbank weist der Bericht zusätzlich zwölf offene Einträge aus. Die letzten vier Spalten beziehen sich nur auf den Hauptteil. Spiele folgen dem Übungstyp, Hindernisse der Stationsliste. Bei unbekannten Mengen bleibt der Kandidat in der Auswahl. Die letzte Spalte zählt die Fälle, in denen mindestens eine benötigte Menge im Bestand fehlt.

| Gruppe | Aufwärmen | Hauptteil | Cooldown | Ohne Hindernisse | Spiele | Hindernisse | Bestand unklar |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Kinder 6–9 | 13 | 5 | 4 | 5 | 0 | 0 | 0 |
| Jugend 9–14 | 18 | 35 | 13 | 33 | 3 | 2 | 14 |
| Erwachsene 18+ | 22 | 148 | 13 | 105 | 9 | 43 | 95 |
| Gemischt 6+ | 12 | 5 | 4 | 5 | 0 | 0 | 0 |
| Gemischt 6–14 | 13 | 5 | 4 | 5 | 0 | 0 | 0 |
| Gemischt 9+ | 17 | 32 | 13 | 30 | 0 | 2 | 14 |
| Kontrollgruppe 5 Jahre | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

Für gemischte Gruppen ab sechs Jahren bleiben im Hauptteil Aufstehen vom Stuhl, beidbeiniger Fersenheber, Run-Walk-Intervalle, Einbeinstand und Wandliegestütz. Alle fünf haben ältere Kompatibilitätsbewertungen. Zuerst altersgerechte Spiele und Hindernisvarianten fachlich prüfen und fehlende Bestände erheben. Bei knapper Auswahl bleiben die Altersgrenzen bestehen. Kapazität für parallele Stationen und Nutzbarkeit der jeweiligen Fläche sind separat zu prüfen.

### Prüfung der Altersbereiche

Auf einer isolierten Datenbankkopie erzeugte die lokale Planung für 6–9, 9–14, 18+, 6+, 6–14 und 9+ jeweils eine 75-minütige Einheit für 16 Personen auf jeder der vier Vereinsflächen. Alle 24 Kombinationen lieferten zwei Aufwärmübungen, vier Hauptübungen und zwei Cooldown-Übungen ohne blockierenden Validierungsfehler. Das höchste Übungsmindestalter lag je nach Gruppe bei 6, 8 oder 16 und jeweils innerhalb der gewählten Untergrenze. Die Prüfung deckt einen Ganzkörper-/OCR-Zirkel ab. Sie bestätigt weder reale Wege, Aufsicht und Material vor Ort noch die Qualität externer KI-Vorschläge.

### Technischer Prüfstand

382 Tests in 105 Dateien sowie Typprüfung, Lint, Architekturprüfung, UI-Prüfung, Produktionsbuild und schreibgeschützter Katalogaudit bestanden. Im aktuellen Produktionsbuild bestanden 28 gezielte Chromium-Fälle. Darunter waren die 320-Pixel-Fachprüfung, Auswahl eines freigegebenen Spiels, Stationswechsel mit Rückgängig, Kopieren, Kombination auf 150 Minuten, Excel-Rundlauf, Gruppenwechsel und Altersgrenzen. Der frühere Durchlauf über 127 Fälle bezog sich auf den vorherigen Stand. Eine unvollständige Freigabe erhält Begründung und Auswahl. Erst das Speichern setzt das Formular zurück. Die damalige [Gzip-Warnung](../performance/navigation.md) ließ sich nach dem Wechsel auf Next.js 16.5.3 im Wiederholungstest nicht mehr auslösen.

### Abnahme mit Trainern

1. Gemischte Gruppe auswählen, Ziel und Gelände setzen, erste Vorschau erzeugen. Zeit, Korrekturen und Rücksprünge bis zur brauchbaren Einheit festhalten.
2. Bestehende Einheit für weniger Personen und ein gesperrtes Hindernis anpassen. Nur betroffene Stationen ändern. Aufwärmen, Hauptteil, Cooldown, Gesamtzeit und Schutzprofil prüfen.
3. Eigene Stationen zusammenstellen, eine Übung austauschen, zurücknehmen und wiederholen. Nach Speichern und erneutem Öffnen Reihenfolge, Level, Dauer und Programmierung vergleichen.
4. Mobil mit einer Hand zur nächsten Station wechseln. Bei Wechsel zwischen 40 × 20 m Kunstrasen, großem Feld, Hindernisfläche und 400-m-Bahn fehlende Wege- und Kapazitätsangaben ausdrücklich zeigen.
5. Die Ergebnisse pro Weg mit der bisherigen Version vergleichen. Entscheidende Kriterien sind Zeit bis zur nutzbaren Einheit, unbeabsichtigt verlorene Änderungen, übersehene Konflikte und die Fähigkeit, eine Alternative ohne Hilfe auszuwählen.

Die offenen Aufgaben und die Reihenfolge stehen in [plan.md](../../plan.md).
