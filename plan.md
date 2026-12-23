# OCRCraft – Plan bis zur Freigabe

Eine Trainerin soll für eine gemischte Gruppe eine Einheit aus Gruppe und Ziel, einer früheren Einheit oder einem leeren Plan erstellen, prüfen, speichern und draußen durchführen.

Die [Prüfberichte](./docs/reviews/README.md) führen zu den Arbeitsunterlagen und historischen Nachweisen. Die [App-Prüfung nach Migration 140](./docs/reviews/app-review.md#stand-nach-migration-140) dokumentiert die Bedienung. Die [Katalogprüfung bis Migration 143](./docs/catalog/outdoor-imports.md#stand-nach-migration-143) ergänzt die neuen Bilder und Muskelzuordnungen. Zum Vergleich dienen die [P1-Prüfung](./docs/p1-review-2026-11-09.md), der [Katalogbericht](./docs/catalog-startup-review.md) und die [Ladezeitmessung](./docs/performance/navigation.md).

## Umgesetzt und geprüft

- **Vor-Ort-Check im Trainermodus.** Tatsächliche Gruppengröße, Aufsicht und nutzbare Stückzahlen mit den geplanten Aufbauten abgleichen. Personalzuordnung, Geräte und Laufwege müssen vor Ort geprüft werden. Eingaben gelten für die geöffnete Ansicht. [Prüfbogen mit 16 Vorschlägen und leerer Materialliste](./docs/training/field-check.md).
- **Fachprüfung nach Warteschlange.** Eigene Ansichten für Outdoor 6+, Outdoor-Importe und Vereinspläne. 24 Treffer je Seite, Namenssuche in DE und EN, Filter für fehlende Bildfreigaben, ungeklärtes Material und ausstehende Entscheidungen. Offene Entscheidungen je Liste in der App prüfen. Keine automatischen Freigaben.
- **Externer KI-Test.** Zwei einzeln autorisierte Testanfragen mit synthetischen Daten an den konfigurierten OpenAI-Endpunkt. Auf HTTP 400 mit `unsupported_value` folgte nach Weglassen der optionalen Temperatur HTTP 200. Der gemeinsame JSON-Client und der Trainingsadapter verwenden denselben Anfrageaufbau. 30 Minuten, 1/2/1 Übungen, keine Beanstandung durch Schema und Trainingsvalidierung. Der Anbieter bleibt deaktiviert. Kein Training gespeichert.

- **Gruppen und Vorlagen.** Gemeinsame Altersauswahl in allen Planern. Zusätzliche Bereiche für gemischte Gruppen sind aufklappbar. Quick Create sortiert Vorlagen zuerst nach Altersbereich und Zielgruppe. Bei Lücken im zugeordneten Schutzprofil erscheint ein Hinweis in Auswahl und Vorschau.
- **Planung mit vorhandenem Material.** Je Phase Anzahl der Treffer für einen Aufbau, Suchliste, erforderliche Parallelaufbauten und ungeklärter Bestand. Die Angaben ersetzen keine Prüfung von Gesamtmaterial und Aufsicht.
- **Stationswechsel.** Vorschläge für betroffene Hauptteilstationen mit Vergleich von Minuten, Material, Platz und Aufsicht. Änderungen werden erst nach Bestätigung in den Entwurf übernommen. Bei erzeugten Plänen werden die Vorschläge vorab serverseitig geprüft. Manuelle Pläne lassen sich in einem Schritt zurücksetzen.
- **Katalog und Verwaltung.** Trainerfreigaben, Bildfreigaben und Pflichtfelder im Qualitätsbericht getrennt. Leere Trainingsliste auf dem Telefon vereinfacht. Muskelkarten und Medienformulare laden beim Öffnen, Notizen bleiben beim Einklappen erhalten.

- **Startdaten und Verein trennen.** Migration 139 ergänzt [sechs eigene Bilder](./docs/catalog/outdoor-imports.md#bilder-der-startdatei) für die Startdatei. Migration 140 gibt den [vier Vereinshindernissen](./docs/training/club-sheets.md) Altersvorschläge und Alternativen. Ohne gemessene Freizone und Gerätemaße ist die Fachfreigabe gesperrt. Die 49 Stationskarten behalten ihre Originale. 43 benötigen noch eine Entscheidung.
- **Excel-Blockplanung.** Eine zweite Tabelle erhält Titel, Intervalle, Runden, Leiter, Partnerwechsel und weitere Vorgaben. Die Vorschau zeigt sie vor dem Import. Bei alten Vorlagen ohne Blockplanung weist sie auf fehlende Werte hin.
- **AI-Entwürfe.** Die Sammelfreigabe gilt nur für ausdrücklich ausgewählte Vorschläge der sichtbaren Seite. Vor der Übernahme prüft der Server jeden Vorschlag erneut.
- **Planung beschleunigen.** Gesperrte Übungen vor dem Laden der Details ausfiltern. Der Audit behält Einblick in ausstehende Karten. Beim Speichern wird die Freigabe erneut geprüft.

- Die [Outdoor-Importprüfung](./docs/catalog/outdoor-imports.md) ordnet 981 aktive Importe nach ursprünglichem Material, Alter, Bildstatus und möglichen Dubletten. Migrationen 098 bis 138 ergänzen 694 Outdoor-Vorschläge in DE und EN, davon 69 ab 6, sowie 287 eigene Studiokarten. 969 neue Einzelillustrationen mit App-Prompt warten auf Bildprüfung. Die Fachprüfung öffnet man in der Übungsbibliothek über „Outdoor-Importe prüfen“.

- Trainingsziele, Bewegung und primäre Körperregion sind für alle 1.204 aktiven Einträge hinterlegt. In der Bibliothek lassen sich Ziel, Dehnen und Muskelgruppen kombinieren. Die Hüftbeuger sind als eigene Muskelgruppe filterbar. Die Outdoor-Prüfung zeigt den aktuellen Gerätebedarf der ausgearbeiteten Varianten. Die Vorschläge zu importierten Bewegungen beruhen auf den Quelldaten und müssen fachlich geprüft werden. 255 Dubletten wurden unter Erhalt der Quellen archiviert. Seit Migration 124 kann der Editor auch verknüpfte Übungen speichern. Er verarbeitet längere Beschreibungen und Aliaslisten mit Kommas in einzelnen Namen. Die 20 Vereinsaktivitäten haben englische Anleitungen.
- Der Bildexport liest die gesamte Warteschlange seitenweise. Migration 105 gruppiert zusammengehörige Schritte und gleicht deutsche und englische Bildfolgen ab. Der Filter „Trainingsort“ trennt 287 reine Studioübungen vom Vereinsbestand. In der Arbeitsdatenbank haben alle 981 aktiven Importe einen Altersvorschlag und eine Bildzuordnung. Die Warteschlange für fehlende Bilder ist leer.
- Der Vorlagenkatalog enthält 31 Vorlagen mit Filter nach Trainingsform. Neu sind ein gemischter Viererzirkel ab 6, Tabata Style, EMOM, AMRAP und ein Calisthenics-Zirkel. Quick Create übernimmt die Stationsfolge aus dem verfügbaren Bestand. Trainerwünsche und Ausschlüsse haben Vorrang.
- Die Migrationen 096 und 097 ergänzen vier Stationsvorschläge sowie 23 Diagramme zur Prüfung. Drei Namenspaare sind ohne ID-Wechsel unterscheidbar. Beide Suchindizes der Arbeitsdatenbank enthalten je 1.204 Einträge.

- [Alters- und Bildabgleich der vier Vereinspläne](./docs/training/club-sheets.md) mit 49 Karten und 37 geprüften Bildzuordnungen. Die Trainingsansicht nennt die Gründe je Station. Die Freigabe prüft die aktuelle Gruppe, Altersgrenzen, Zielgruppen und Fachprüfung erneut. Sieben Bilder sind in Korrektur.
- Neun Bereiche nutzen gemeinsame Listen, Raster und Detailansichten. Die Duplikatprüfung lädt 20 Paare pro Seite und zeigt die Gesamtzahl. Im mobilen Training bleiben Zeitbudget, Phasen und Trainermodus direkt erreichbar.
- Beide lokalen Planer und simulierte KI-Vorschläge wurden für fünf Gruppenkonstellationen in DE und EN auf vier Flächen mit Alters- und Zeitprüfung verglichen.

- Die vier Vereinspläne liegen in der Arbeitsdatenbank als Entwürfe mit je 60 Minuten. Der 16.11.2026 gilt ab neun Jahren, die übrigen drei für 6–9. Die neue [Druckansicht](./docs/training-print-layout.md) kombiniert für alle Altersgruppen einen Zeitplan mit Stationskarten.
- Eigene Bedienelemente, kompakte Navigation, drei Einstiege auf der Startseite und getrennte Seiten für vorhandene und fehlende Medien sind umgesetzt. Bei 16 vergleichbaren Wechseln im Entwicklungsmodus sank der Median auf 401 ms.

- [Manuelle Planung und Gruppenübernahme](./docs/reviews/app-review.md#planerwechsel-und-manuelle-planung) mit Vergleich vor der Übernahme, eigenen Sicherungen, Suche, Zeitbudget, Rückgängig und Wiederholen. Ein programmierbarer Hauptteil mit bis zu acht Übungen. Nur ganz leere Phasen lassen sich automatisch füllen.
- Kopien erhalten Reihenfolge und Blockprogrammierung. Die Neuplanung zeigt die Vorgaben vorab. Wiederholte Speicheranfragen mit demselben Schlüssel erzeugen nach einem Verbindungsabbruch keine zweite Einheit. KI-Fehler benennen Phase und Position.
- Stationsvorschau mit Leveln, Aufsicht, Materialbedarf und Belegung. Gemeinsame Felder für Alter, Dauer und Gruppengröße. [Fachprüfung und Outdoor-Abdeckung](./docs/reviews/app-review.md#fachprüfung-und-outdoor-abdeckung) mit versionierten Entscheidungen und einem schreibgeschützten Bericht für beide Datenbanken.
- [Outdoor 6+](./docs/outdoor-six.md) mit vier Übungen, vier Spielen und vier bodennahen Hindernissen auf Deutsch und Englisch. Die Fachprüfung je Fassung steuert die Auswahl. Die Suche im manuellen Hauptteil trennt Übungen, Spiele und Hindernisse.
- „Ersetzen“ zeigt vor dem Wechsel Zeit, Aufbau, Wechsel, Material, Aufsicht und Belegung einer Station. Reihenfolge, Dauer und alle übrigen Stationen bleiben erhalten. Rückgängig ist möglich.
- Kopie und Kombination zeigen vor dem Speichern die aktuelle Gruppengröße, die vorherigen Teilnehmerzahlen, Dauer, Material und Kapazität. Unpassende Kombinationen werden abgewiesen. Excel prüft die gewählte Gruppe, den Ort und die Zeiten einschließlich der letzten Übung und verlangt eine bestätigte Vorschau. Speichern prüft den aktuellen Stand erneut.
- Beim Vorlagenwechsel in Quick Create lassen sich bisherige und neue Werte vergleichen. Abbrechen behält die Eingaben. Bei Kopie und Kombination sind jüngstes Alter und Teilnehmerzahl im Prüfdialog änderbar. Die Neuplanung verwendet die erneut geprüften Werte.

## P1 · Als Nächstes im Planer

| Reihenfolge | Aufgabe | Woran wir den Abschluss erkennen |
| --- | --- | --- |
| 1 | Outdoor 6+ fachlich abnehmen | Mit dem [Prüfbogen](./docs/training/field-check.md) unter „Übungsbibliothek → Outdoor 6+ · Fachprüfung“ die 16 Vorschläge einzeln prüfen. Alter, Wege, Aufsicht, Freizonen und Kapazität vor Ort bestätigen. Die reale Verfügbarkeit von Hütchen, Schaumstoffbällen und geprüften Bandankern eintragen. Erst danach die freigegebenen Stationen im Verein einsetzen. |
| 2 | Excel-Austausch | Alter, Gruppengröße, Organisation und Streckendaten der Quelle mit den Zielwerten vergleichen. Erst nach Bestätigung übernehmen. Standortdaten und private Notizen nur nach ausdrücklicher Auswahl exportieren. |
| 3 | Stationswechsel vor Ort abnehmen | Mit dem Vor-Ort-Check Zuständigkeiten und Aufbauten in der Praxis prüfen. Bei manuellen Änderungen vor der Übernahme den vollständigen Entwurf vergleichen. Zusätzliche Ersatzvarianten mit Material nur bei nachgewiesenem Bestand anbieten. |
| 4 | Wiederherstellung und echte Anbieter | Verändertes Material nach Abbruch, Phasentausch und mehrere Hauptteile mit einem eingerichteten KI-Anbieter prüfen. In der Trainerabnahme Bedarf für mehrere manuelle Hauptteile und einzelne freie Plätze klären. |

Für jeden Weg gilt die Freigabe durch den Trainer nach erneuter Serverprüfung. Ein Vorschlag, eine lokale Sicherung und eine gespeicherte Einheit bleiben klar unterscheidbar. React nutzt Anwendungsdienste und Repositories. Fachregeln bleiben unabhängig von React und DuckDB.

## P1 · Katalog und Startdaten

- [x] **Importe bis Migration 138 aufarbeiten.** Von 989 offenen Alterseinträgen nach Migration 115 erhielten 785 einen Altersvorschlag. Die übrigen 204 waren Kopien. Von 971 fehlenden Bildern entfielen 204 auf diese Kopien. Für die 767 verbleibenden Karten liegen Einzelillustrationen vor. Alle Importe bleiben bis zur Fachfreigabe für die Planung gesperrt. Die erneute Prüfung mit Startdatei 140 steht im [Gesamtbericht](./docs/reviews/app-review.md#stand-nach-migration-140).

- [ ] **Vier Vereinsentwürfe abnehmen.** Alterskonflikte und Freigaben pro Station klären, offene Geräte und Spiele auswählen, Gruppengrößen bestätigen. 20 neue Inhalte fachlich abnehmen. Sieben Abbildungen korrigieren und für alle 37 die Bildprüfung und Rechte abschließen. Am 28.09. die Auswahl der Dehnübungen für vier Minuten festlegen.

Diese Arbeit kann parallel zur Planung erfolgen. Die Reihenfolge schützt bestehende Trainings, Versionen, Medien und stabile IDs.

- [ ] **Freigabestand ausliefern.** Ungeprüfte Altbestände fachlich beurteilen. Personenfreie Freigaben für übertragbare Inhalte konzipieren. Derzeit werden private Prüfereignisse beim Export entfernt. Am Ziel benötigen die neuen Einträge eine lokale Entscheidung.
- [ ] **Bestand prüfen und Lücken schließen.** Aktive, importierte und archivierte Hindernisse, Spiele, Geräte und Übungen klassifizieren. Mindestalter, Erfahrung, Risiko, Voraussetzungen, Aufsicht, Kapazität, Material, Bewegungsmuster, Ziel, DE/EN-Anleitung, Level und Alternativen abgleichen. Der schreibgeschützte Audit nach Migration 143 zählt 1.204 aktive Einträge in der Arbeitsdatenbank. Alle haben vollständige Planungsmetadaten. Die Fachfreigabe und die Eignung für eine konkrete Gruppe werden separat geprüft. Die [30 Unterschiede zwischen den Muskelangaben der Quellen](./docs/catalog/muscle-review.md) sind geprüft. Bei 68 Importen weichen die Regionen der Vereinsvariante von den Quelldaten ab. Übersetzungen auf fachliche Richtigkeit prüfen. Die Startdatenbank enthält 1.184 aktive Einträge. Keine aktiven Namensdubletten in DE oder EN. Keine wortgleichen längeren Anleitungen. Die 2.142 offenen Ähnlichkeitspaare prüfen, zuerst die 44 Outdoor-Paare. CSV-Berichte unter `artifacts/startup-catalog-audit/` mit `npm run data:audit-startup` aktualisieren.
- [ ] **Abdeckung nachweisen.** OCR-Hindernisfamilien und Progressionen, Calisthenics, funktionelle und CrossFit-typische Grundbewegungen, Lauf-, Koordinations-, Partner- und Teamspiele sowie Aufwärmen und Cooldown in einer Matrix prüfen. Outdoor-Varianten brauchen geeignetes Material, Untergrund, Last, Aufbau, Wechselzeit und eine praktikable Alternative. Im Hauptteil 6+ sind fünf Einträge verfügbar. Je nach Gruppenkonstellation 26 oder 27 weitere Vorschläge warten auf die Fachprüfung, darunter vier Spiele und vier Hindernisse. Zwei Hindernisse brauchen je acht Hütchen. Altersgrenzen bei knapper Auswahl beibehalten.
- [ ] **Medien einzeln abnehmen.** Alle 1.204 aktiven Einträge der Arbeitsdatenbank haben ein Bild zur Prüfung oder ein freigegebenes Bild. Das [Verzeichnis nach Themen](./docs/catalog/outdoor-imports.md#einzelprüfungen-nach-themen) verlinkt die Einzelprüfungen einschließlich der [Armübungen](./docs/catalog/gym.md#migration-137) und der [Bein- und Rumpfübungen](./docs/catalog/gym.md#migration-138) am Kabel. Die 969 neuen Illustrationen und zwölf älteren Bildzuordnungen anhand der jeweiligen Ausführung prüfen. Zuletzt gab es keine Abweichungen zwischen Anleitung und Materialliste bei bebilderten Importen im automatischen Abgleich. Elf markierte Altbilder aus den Migrationen 109 und 116 sowie drei mit Bildaufträgen verknüpfte Entwürfe separat prüfen. Vor der Illustration Quelle, Variante und Anleitung abgleichen. [42 priorisierte Fälle](./docs/reviews/archive/2026-11-08/README.md) mit 27 Korrekturen und 15 Trainerprüfungen bearbeiten. Für alle Bilder und Videos Variante, Anatomie, Text, Last, Griff, Positionen, Spielrollen, Wege, Hindernisgeometrie, Freizonen, Primärmedium und Rechte dokumentieren. Unpassende Medien sperren. Fehlende Bilder nach Geräteklassifikation mit dem bestehenden Prompt als `pending` ergänzen. Aktuelle Aufgaben mit `npm run exercise:images:codex-tasks` und `npm run exercise:images:codex-review` ermitteln.
- [x] **Startdatei 144 erstellen.** 1.184 aktive Karten, 1.230 Medien, 981 von 981 Importen mit Altersvorschlag und Bild. Suchindizes für DE und EN erneuert. Export prüft Paketpfade und Prüfsummen, verweigert private Vereinsblätter und entfernt Konten, Zugangsdaten, Sitzungen und Prüfer-IDs.
- [x] **Startdatei verkleinern.** Der [Katalogexport](./scripts/build-initial-database.mjs) übernimmt alle Tabellen in eine neue Datei und prüft ihren Inhalt vor der Veröffentlichung. Version 144 belegt rund 43 MB statt 199 MB und liegt direkt in Git.
- [x] **Katalog und Druckbilder auf WebP umstellen.** [Migration 144](./src/server/db/migrations/144_packaged_webp.sql) gleicht Pfad und Prüfsumme ab. Die 1.103 konvertierten Katalogdateien belegen zusammen 126 MB. Alle 1.230 Medien der Startdatei verwenden WebP. Freigabestatus und Bildmaße bleiben erhalten.
- [x] **Ältere Startkarten bebildern.** Die Migrationen 141–143 korrigieren drei Muskelzuordnungen und präzisieren die deutschen und englischen Schritte von 49 Karten. 130 einzelne WebP-Illustrationen aus dem App-Prompt schließen die Bildlücken. Alle 1.184 aktiven Startkarten und 1.204 aktiven Vereinskarten haben mindestens ein Bild.
- [ ] **Bildentwürfe abnehmen.** In der Startdatei warten 1.213 Medien auf eine Entscheidung. Zuerst Aufbau, Geräte, Griffe, Kontaktpunkte und Abstiege der Hindernisse vor Ort mit den Abbildungen vergleichen. Die neuen Bilder sind keine Freigabe.

## P1 · Methodik und Vereinsabnahme

- [ ] **Altersgruppen bestätigen.** 6–9, 9–14, Erwachsene und gemischte Gruppen mit vorhandenen Vorlagen und Schutzprofilen abgleichen. Erwachsene starten vorläufig bei 18. Verein entscheidet über 15–17 und die separate Lücke für Fünfjährige. Je Altersbereich geeignete Alternativen für alle drei Phasen nachweisen.
- [ ] **Flächen vermessen.** Großes Feld, Hindernisfläche, Kunstrasen 40 × 20 m und Feld mit 400-m-Bahn gemeinsam vor Ort prüfen. Nutzbare Teilflächen, Wege, Belegung, Ein- und Ausgänge, Bahnbreiten, Sicherheitsabstände, Wetter, Untergrund und Geräte aufnehmen. Keine pauschale Freigabe für Drops, Zugübungen oder scharfe Gegenstände auf Kunstrasen.
- [ ] **Gemeinsame Trainingsregeln versionieren.** Quellen, Vereinsentscheidungen und Heuristiken trennen. Ziel und Erfahrungsstand, progressive Vorbereitung, Technik vor Ermüdung, Belastungssteuerung, Erholung, Bewegungsbalance und Zeit einschließlich Aufbau und Wechsel prüfen. Strecken, Runden und Shuttles mit bestätigten Wegen und Zeitbudgets berechnen. Gelände, Aufsicht, Qualifikation, Alter, Material und Kapazität auf allen Wegen durchsetzen.
- [ ] **KI und lokale Planung vergleichen.** Calisthenics-Einstieg, OCR-Technik, Outdoor-Zirkel, Rig & Run, 400-m-Runden, Kunstrasenspiele, Engpässe und ungeeignete Flächen abdecken. Nach dem synthetischen Einzeltest den vollständigen Ablauf mit einem vom Verein aktivierten Anbieter prüfen. Reale Laufzeiten und Stationswechsel mit Trainern abnehmen.

## P1 · Bedienung und Konsistenz

- [x] Vor Kopie und Kombination Ort, Vereinsgelände und verfügbare Mengen im Prüfdialog anpassen. Änderungen verwerfen die letzte Bestätigung. Vereins-, Gruppen- und Quellgrenzen bleiben bei erneuter Serverprüfung wirksam.

- [x] Seitenköpfe, Formularabschnitte, Schritte, Schnellzugriffe und Symbole in [eigenen Komponenten](./docs/ui-components.md) zusammenführen. Trainingsplaner, Trainingsdetails, Schutzprofile, Hilfe und Administration umstellen.
- [x] Neun Übersichten mit gemeinsamer Filterleiste, Ergebniswerkzeugen und flexiblen Karten ausstatten. Muskel- und Facettenauswahl beim Schließen erhalten und vor der Paginierung anwenden.
- [x] AI-Instanzen als responsive Tabelle mit erreichbaren Bearbeitungsaktionen anzeigen. Das ungenutzte Profilfenster entfernen und die eigene Profilseite beibehalten.
- [ ] Pro Seite eine Hauptaktion. Weitere Werkzeuge und lange Formulare aufklappbar bündeln. Die umgestellten Listen und Raster mit Trainern anhand konkreter Such- und Bearbeitungsaufgaben abnehmen.
- [x] Gruppenoptionen, Phasenköpfe, Stationsfelder, Übungseigenschaften, Rollen, Profil, Medien und Verwaltung auf die [gemeinsamen Editoren](./docs/ui-components.md#editoren-und-dialoge) umstellen. Die Bestätigung einer Aktion erhält ein eigenes Formular. Ein Abbruch lässt das übergeordnete Formular offen.
- [x] Stationsformat im Planer, beim Hinzufügen, beim Bearbeiten und in der Servervalidierung aus der gemeinsamen Liste beziehen.
- [x] Gemeinsame [DE/EN-Oberflächentexte](./docs/ui-components.md#sprache-und-formulare) für Dashboard, Kataloge, Planer, Editoren, Detailansichten und Verwaltung einbinden. Sprache auch auf dem Server übernehmen. Die zentralen Ansichten bei 320, 390, 768 und 1.425 px, Tastatur und beiden Farbschemata prüfen.
- [ ] Dynamische Fach- und Prüfmeldungen, ältere Kataloganleitungen und gespeicherte Trainings getrennt von den Oberflächentexten auf fehlende Übersetzungen prüfen. Sicherheitsangaben bei fehlender Übersetzung im Original erhalten.

- [ ] Für die Bibliothek eine direkte Übernahme der aktuellen Planerfilter anbieten. Verfügbare Aufsicht neben der benötigten Aufsicht zeigen.
- [ ] In der Vorlagenübersicht die aktuelle Gruppe übernehmen und Konflikte jeder vorgegebenen Station begründen.

## P2 · Leistung und Wartbarkeit

- [x] Die fehlenden Bilder und den Bearbeitungsstand der Bildserien erst über „Fehlende Bilder“ laden. Filter und Direkteinstiege behalten.
- [ ] **Langsame Navigation nach Lesepause untersuchen.** In drei Produktionsläufen mit jeweils 28 Wechseln lagen die Mediane bis zur Ansicht bei 303–673 ms. Der langsamste Aufruf der Übungen brauchte 5.940 ms bis zur Ansicht, davon 4.991 ms für die Seitenanfrage. Datenbanköffnung, Wartezeit und SQL pro Route mit Zeitstempel erfassen. Die Messung unter vergleichbarer Last in Entwicklung und Produktion wiederholen.
- [ ] **Erste Bedienaktion untersuchen.** Nach der Umstellung der Prüflisten und dem verzögerten Rendern entfernter Karten lag der Median bis zur ersten Aktion in der Übungsbibliothek bei 575 statt 658 ms. Über alle 28 Wechsel lag er bei 271 statt 279 ms. Die längste Wartezeit bis zur Ansicht stieg auf 876 ms. Kaltstart, Datenbanköffnung und Browserarbeit bei identischen Pausen wiederholt messen. Siehe [Messreihe](./docs/performance/navigation.md#messreihe-nach-migration-140).

- [x] Interne Linkwechsel und direkt anschließende Ansichtswechsel [im Browser messen](./docs/performance/navigation.md). Die Medieninventur erst auf Anforderung starten und die Wiederverwendung einer Verbindung zeitlich begrenzen.
- [x] Dateisperre, Verbindungsaufbau, Warteschlange, Dashboard und Medien getrennt messen. Datenbankverbindung begrenzt wiederverwenden und Aufgabendetails erst beim Öffnen laden. [Gzip und Antwortgrößen](./docs/performance/navigation.md#navigation-und-kompression-mit-nextjs-1653) mit aktivierter Kompression, Rückstau und Speicherwerten prüfen.
- [ ] Kaltstart und Dateizugriff unter gleichzeitiger Last weiter beobachten. Die längere Wiederverwendung kann externe Wartungsprozesse verzögern.
- [x] Auswahlfelder, Programmierung, Anmeldung und Einrichtung zusammenführen. Profil, Seitenleiste und Muskelkarte verwenden die gemeinsamen Schaltflächen. Der Wartbarkeitsbericht findet in 224 UI-Dateien keine separat gestalteten Buttons mehr.
- [ ] 57 wiederholte Klassengruppen aus `npm run audit:maintainability` nach Verhalten prüfen. Kartenköpfe und gleiche Oberflächen zuerst teilen. Große Planer, Detail- und Medienseiten aufteilen. Nutzung und Migration alter Sicherungen, Links und KI-Fallbacks vor Entfernung klären.

## Freigabeprüfung

Die [Trainerabnahme](./docs/reviews/app-review.md#abnahme-mit-trainern) mit Zeit bis zur nutzbaren Einheit, Korrekturen, verlorenen Änderungen und erkannten Konflikten protokollieren. Technische Prüfungen aus dem Projektverzeichnis ausführen.

```bash
npm run check:architecture
npm run check:ui
npm run typecheck
npm run lint
npm test -- --run
npm run build
npm run test:e2e
npm run data:audit-startup
```
