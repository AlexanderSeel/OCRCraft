# Übungsimporte für Outdoor und Studio

[Prüfberichte](../reviews/README.md) · [Prüfbogen für den Platz](../training/field-check.md)

## Stand nach Migration 143

Die [Muskelprüfung](./muscle-review.md) dokumentiert alle 30 Quellenkonflikte. Migration 141 korrigiert drei Zuordnungen. Migration 142 präzisiert die Schritte bei 49 bislang unbebilderten Startkarten, darunter 41 mit allgemeinem Platzhaltertext. Beim Handtuch-Hang sind zwei Handtücher erfasst. Der Weaver und die feste Fußplattform am Rig werden separat geführt. Für neu angelegte Geräte ist der Bestand bis zur Bestätigung vor Ort null.

[Migration 143](../../src/server/db/migrations/143_seed_illustrations.sql) enthält die exakten Bildprompts für [130 einzelne WebP-Dateien](../../public/generated/exercises/named/seed-cards/). 117 Folgen haben drei Schritte, 13 haben vier. Der Export prüft die Dateihashes. Die Startdatei enthält 1.230 Medien für 1.184 aktive Karten. Jede aktive Karte hat mindestens ein Bild, 1.213 Medien warten auf Prüfung. Bestehende Bilder und lokale Entscheidungen bleiben erhalten.

## Importbestand

Von den 981 aktiven Importen sind 694 für draußen vorgeschlagen. Die übrigen 287 bleiben dem Studio zugeordnet. Alle 981 aktiven Importe haben einen Altersvorschlag und eine Bildzuordnung. 969 Einzelillustrationen sind neue Entwürfe mit App-Prompt. In der Arbeitsdatenbank hatten zwölf Karten bereits Bilder. Die fachliche Freigabe und die Prüfung der Medien stehen separat aus.

## Was zuerst zu prüfen ist

1. **Übungsbibliothek → Outdoor-Importe prüfen** öffnet die 694 Outdoor-Vorschläge. Mindestalter je Karte beachten. Für eine Gruppe ab sechs kommen zunächst nur die 69 Karten mit 6+ infrage. Die übrigen brauchen eine ältere Gruppe. Aufbau, Aufsicht, Können, Alternativen und Material vor der Freigabe prüfen.
2. **Medien** getrennt beurteilen. Jede der 969 Illustrationen enthält die drei Schritte einer Übung. Die Prompt-Vorlage stammt aus `buildExerciseImagePrompt`. Präzisierungen zum Seitgang mit Miniband, zur Seitdehnung im Kniestand, zur Beckenbrücke mit Schritten, zur Fersenbewegung, zum Ausfallschritt mit Drehung, zur Brustkorbdrehung, zum Kniehub und zur Kniebeuge mit Miniband stehen im gespeicherten Prompt. Prompt, Figur, Schrittzahl, Prüfsumme und Dateipfad sind am Medium gespeichert. Keine automatische Bildfreigabe. Die zwölf vorhandenen Bildzuordnungen nach den Textänderungen erneut abgleichen.
3. **Dubletten** zeigen 44 priorisierte Paare. Perspektiven, Varianten, Last und Griff vergleichen. Auch bei gleichem Namensteil können Voraussetzungen und Material abweichen. Vor einem Zusammenführen prüfen, welche Karte Alter, Anleitung und Trainingsbezüge behalten soll. Die Migrationen 102, 106, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137 und 138 haben 255 abgeglichene Kopien archiviert und ihre Quellverweise sowie passende Suchnamen übernommen. Die übrigen Paare bleiben getrennt.
4. **Restbestand** mit `npm run data:audit-startup` aktualisieren. Unter `artifacts/startup-catalog-audit/` enthält `ocrcraft_duckdb-imports.csv` die Reihenfolge, die ursprüngliche Ausrüstung, die Vereinsausrüstung, Bildstatus, Vergleichs-IDs und Planungssperre. `ocrcraft_duckdb-outdoor-pairs.csv` listet die priorisierten Paare. Die Sortierung ist eine Heuristik. Für den Geräteabgleich müssen beide ursprünglichen Datensätze unter `data/` liegen.

## Einzelprüfungen nach Themen

Die Tabellen enthalten die ursprünglichen Bezeichnungen, Änderungen an der Ausführung, Altersvorschläge, Material, Bildpfade und die Gründe für Zusammenführungen. Die Prüfung der Migration 116 schließt den Nachtrag aus 117 ein. Migration 124 betrifft den Editor.

| Bereich | Migrationen |
| --- | --- |
| [Eigengewicht, Stütz und Hang](./bodyweight.md) | [113](./bodyweight.md#migration-113) · [114](./bodyweight.md#migration-114) · [115](./bodyweight.md#migration-115) · [116](./bodyweight.md#migration-116) · [118](./bodyweight.md#migration-118) |
| [Bänder, Gleichgewicht und tragbare Lasten](./equipment.md) | [119](./equipment.md#migration-119) · [120](./equipment.md#migration-120) · [121](./equipment.md#migration-121) · [122](./equipment.md#migration-122) · [123](./equipment.md#migration-123) |
| [Arm-, Schulter- und Beinübungen mit freien Gewichten](./free-weights.md) | [125](./free-weights.md#migration-125) · [126](./free-weights.md#migration-126) · [127](./free-weights.md#migration-127) · [128](./free-weights.md#migration-128) · [129](./free-weights.md#migration-129) · [130](./free-weights.md#migration-130) |
| [Studio, Maschinen und Kabelzüge](./gym.md) | [131](./gym.md#migration-131) · [132](./gym.md#migration-132) · [133](./gym.md#migration-133) · [134](./gym.md#migration-134) · [135](./gym.md#migration-135) · [136](./gym.md#migration-136) · [137](./gym.md#migration-137) · [138](./gym.md#migration-138) |

## Trainingsort in der Bibliothek

„Verein inkl. offener Prüfung“ zeigt standardmäßig 917 aktive Karten. „Outdoor“ filtert nach eingetragener Eignung, „Outdoor-Eignung offen“ nach ungeklärten Fällen. Derzeit ist bei keinem Import der Trainingsort offen. „Nur Fitnessstudio“ zeigt 287 Übungen, „Alle Orte“ beide Bestände. Die Eignung für einen Ort ersetzt keine Freigabe für eine Altersgruppe.

Die Migrationen 111 und 112 trennen 280 Geräteübungen und 66 weitere Übungen mit spezieller Bank vom Vereinsbestand. Für 336 Studioübungen wurden Anzeigenamen berichtigt. Ungeprüfte pauschale Gerätewechsel wurden zurückgenommen. Ein Kabelzug wird erst dann durch ein Band ersetzt, wenn Zugrichtung, Befestigung, Bewegungsablauf und Belastung für die konkrete Variante beschrieben sind. Die drei zusammengeführten Kopien betreffen Unterarmliegestütz, Hanging Pike und Abrollen am Schlingentrainer. Die Quellverweise bleiben erhalten.

Die beiden Dateien `ocrcraft_duckdb-outdoor-candidates.csv` und `ocrcraft_duckdb-gym-pending.csv` enthalten keine offenen Bildaufträge. Die 287 bebilderten Studioübungen stehen in `ocrcraft_duckdb-gym-only.csv`.

## Trainingsziele und Muskeln

Für alle 1.204 aktiven Einträge enthält `ocrcraft_duckdb-classifications.csv` Ziele, Bewegungsmuster, Hauptbelastung und mitbeteiligte Regionen. „Dehnen“ nutzt das Bewegungsmuster `stretch` und lässt sich getrennt von Mobilität auswählen. Die Zuordnung der Importe ist ein Vorschlag anhand von Zielmuskel, unterstützenden Muskeln und Bewegung. Ein allgemeines Muster wie „gemischt“ kann weitere Präzisierung brauchen. In der Importliste markiert `target_conflict` fünf Kniebeuge- und Aufstiegsvarianten (Gesäß oder Quadrizeps), zwei Schrägbankübungen (Schulter oder oberer Rücken bzw. Brust oder Trizeps), eine Beckenbrücke (Gesäß oder Bauch), eine Vorbeuge (Gesäß oder Rücken), einen Ausfallschritt (Gesäß oder Quadrizeps), das rumänische Kreuzheben (Gesäß oder hintere Oberschenkel), zwei Dips (Brust oder Trizeps), das Beinheben im Sitzen, drei Klimmzugvarianten, das Öffnen der Knie im Sitz, einen Liegestütz am Ball, das Bankdrücken im Neutralgriff (Brust oder Trizeps), die Dehnung der Oberschenkelvorderseite in Bauchlage, eine Drehung auf dem Ball, einen Curl in Rückenlage (Bizeps oder Unterarm), das Schulterdrücken im Sitz (Schulter oder Trizeps), einen Seitstütz (Abduktion oder Adduktion), einen Überzug an der Negativbank (Latissimus oder Brust) sowie Schrägbankdrücken im Untergriff und enges Negativbankdrücken an der Multipresse (Brust oder Trizeps), einen geradarmigen Seilzug (Bizeps oder Latissimus) und das Trizepsdrücken im Untergriff (Bizeps oder Trizeps).

Die Migrationen 106 bis 108 ändern bei 214 Übungen mindestens einen Anzeigenamen und bei 109 die Muskelzuordnung. Bei 43 anspruchsvollen Übungen ist direkte Aufsicht vermerkt. Die nachfolgenden Prüfungen ergänzen das Mindestalter einzeln. Die Spalte `muscle_check` unterscheidet Haupt- und Nebenbelastung. 70 Einträge mit `compare source` benötigen einen Abgleich mit der konkreten Bewegung. Bei der Seitstützvariante hebt die Person beispielsweise das obere Bein an, obwohl der ursprüngliche Name Adduktion nennt.

Die Sprachprüfung erfasst fehlende Namen, Kurztexte, Ausführungsschritte und bekannte Platzhalter in beiden Sprachen. Sie vergleicht auch die Schrittnummern und meldet gleichlautende Schritte. Bei den aktiven Importen gibt es keine solchen Treffer. Fachliche Gleichwertigkeit bleibt einzeln zu prüfen. Die 20 Aktivitäten aus Vereinsplänen haben englische Anleitungen mit Sicherheitshinweisen erhalten. Die ursprünglichen Bezeichnungen bleiben nach Umbenennungen als Aliase erhalten.

## Abschluss der Importprüfung

Der Abgleich über die unveränderten Übungs-IDs zwischen Migration 115 und 138 erfasst alle 1.185 damals aktiven Importe. Die 204 zusammengeführten Kopien wurden archiviert. Ihre Quellen bleiben am jeweils beibehaltenen Eintrag erhalten.

| Stand nach Migration 115 | Damals aktiv | Weiter aktiv mit Alter und Bild | Archivierte Kopien |
| --- | ---: | ---: | ---: |
| Alter und Bild fehlten | 971 | 767 | 204 |
| Nur das Alter fehlte | 18 | 18 | 0 |
| Alter und Bild vorhanden | 196 | 196 | 0 |
| Gesamt | 1.185 | 981 | 204 |

Für die letzten 55 Entwürfe entsprechen die gespeicherten App-Prompts den aus der Arbeitsdatenbank rekonstruierten Vorgaben. Die Ergänzungen präzisieren jeweils die Darstellung. Alle 55 Medien sind als `pending` gespeichert und keines ist als Primärbild gesetzt. Ein erneuter Migrationslauf fand keine ausstehenden Schritte.

## Bearbeitung nach dem Zusammenführen

Migration 124 entfernt die beiden nicht eindeutigen Indizes für Kategorie und Standardphase. DuckDB konnte verknüpfte Übungen beim Speichern dieser Felder nicht aktualisieren. Fremdschlüssel und Suchindizes bleiben erhalten. Die Aliasliste verarbeitet bis zu 4.096 Zeichen, der Kurztext bis zu 2.000 Zeichen je Sprache. Bei einem Komma innerhalb eines Namens den gesamten Namen in gerade doppelte Anführungszeichen setzen.

## Bilder der Startdatei

Migration 139 ergänzt in der Startdatei sechs eigene Entwürfe mit dem jeweiligen App-Prompt. Die Entwürfe sind nicht als Primärbilder gesetzt. Bei Mountain Climber wurde die Beinposition nach einem unpassenden ersten Versuch präzisiert. Vorhandene lokale Bildzuordnungen bleiben erhalten, darunter drei Vereinsbilder. Die sechs neuen Dateien warten auf Bild- und Rechteprüfung.

Die Pfade beziehen sich auf `public/generated/exercises/`.

- Bear Crawl `named/startup/bear-crawl-v1.webp`
- Butterfly Yoga Pose `named/startup/butterfly-v1.webp`
- Incline Push-up `named/startup/incline-push-up-v1.webp`
- Mountain Climber `named/startup/mountain-climber-v2.webp`
- Sit-up with Arms on Chest `named/startup/sit-up-v1.webp`
- Wrist Circles `named/startup/wrist-circles-v1.webp`

Außerhalb der Importe fehlen in der Startdatei noch 130 Bilder für ältere Karten. Lokale Entwürfe wurden nicht übernommen.

## Bildaufträge

Die Bildfolge enthält drei bis sieben Schritte. Migration 105 fasst zusammengehörige Aufbau- und Wiederholungshinweise in einem Schritt zusammen und gleicht die vier abweichenden Schrittzahlen zwischen DE und EN an. Der Export mit `npm run exercise:images:codex-tasks` meldet nach Migration 138 keine fehlenden Bilder. Die bisherige Grenze von 1.000 Aufträgen entfällt. Über `exerciseId` und `id` lassen sich die Aufträge der CSV-Prüfliste zuordnen. Bei Änderungen an Gerät, Altersvorschlag oder Ausführung den Prompt neu erzeugen.

Die Exportprüfung bestätigt lediglich, dass ein Auftrag technisch vollständig ist. Vor der Illustration insbesondere Griffe, Bewegungsumfang und abweichendes Originalmaterial prüfen. Jede Übung erhält eine eigene Datei. Bild und Text bleiben getrennte Fachentscheidungen.

Im separaten Medienprüfbericht haben 27 von 1.316 ausstehenden Medien keinen aus den aktuellen Daten rekonstruierbaren Prompt. 22 gehören zu den 20 Vereinsaktivitäten mit kurzen Originalanleitungen ohne vollständigen Coaching-Datensatz, fünf zu archivierten Übungen. Diese Fälle anhand der Vorlage prüfen. Eine vorhandene Illustration ist keine Freigabe.

## Nächste Durchgänge

Bei neuen Importen zuerst Quelle, Alter, Material, Übersetzungen und Bewegungsweg vergleichen. Die [vier Vereinshindernisse](../training/club-sheets.md) vor Ort vermessen und gesondert abnehmen. Die 287 Studiokarten bleiben aus der Outdoor-Auswahl ausgeschlossen.

## Frühere Altersvorschläge

Die folgenden Tabellen halten die Begründungen vor Migration 113 fest. Für eine konkrete Gruppe gelten die aktuellen Einträge und Freigaben.

### Altersvorschläge aus Migrationen 098 und 099

| Ab | Übungen |
| --- | --- |
| 6 | Fußkreisen im Sitz, Schmetterlingssitz, seitliches Beinheben im Stand, Kniebeuge mit Hochstrecken, Bogenschütze ohne Gerät, Seitneigung im Stand, Handgelenkkreisen |
| 8 | Bärengang diagonal, Dead Bug diagonal, Raupengang, Liegestütz an fester Box, Beinrückseite in Rückenlage dehnen, kurzer Schritt auf der Laufbahn |
| 9 | Seilspringen mit Grundsprung, einbeiniges Wadenheben mit Wandstütz |
| 10 | Standweitsprung mit Stopp, Ausfallschritt vorwärts, Kniehub an der Wand, Seitgang mit Miniband, Bergsteiger im Wechsel, Rückwärtsschritt mit Armheben, Kniebeuge mit Strecken und Drehen |
| 12 | Medizinball-Brustpass, umgekehrter Crunch, Aufrollen mit gekreuzten Armen, Skatersprung mit Pause, breiter Liegestütz |
| 14 | Kniebeugensprung mit Landestopp, Klimmzug im Parallelgriff, Liegestütz zum Seitstütz |
| 16 | Kettlebell-Schwung, Reifen kippen |

Die Alterswerte sind Vorschläge für die beschriebene Variante im Verein. Die [CDC](https://www.cdc.gov/physical-activity-basics/adding-children-adolescents/what-counts.html) empfehlen altersgerechte Bewegung. Die [American Academy of Pediatrics](https://www.healthychildren.org/English/healthy-living/sports/Pages/Strength-Training.aspx) betont Technik und Aufsicht beim Krafttraining. Die Quellen geben diese einzelnen Altersgrenzen nicht vor.

### Weitere Altersvorschläge aus Migration 100

| Ab | Übungen |
| --- | --- |
| 6 | Schnelle Füße am Platz, Ferse anheben im Einbeinstand, Arme öffnen und schließen, oberen Rücken lang machen, sanfter Handflächendruck |
| 8 | Becken kippen im Stand, halbe Kniebeuge mit Pause, Vorbeuge mit weichen Knien, vorderen Oberschenkel in Seitenlage dehnen, Seitdehnung im hohen Kniestand, Trizeps über Kopf dehnen, Schultertippen im Kniestütz |
| 10 | Beckenbrücke mit kleinen Schritten, Fersen im Wechsel antippen, sitzende Viererdehnung, unteres Bein in Seitenlage anheben |
| 12 | Rudern mit gebeugten Knien an niedriger Stange, Stützwechsel Hand und Unterarm, Bergsteiger diagonal, tiefer Ausfallschritt mit Brustkorbdrehung |

Beim Rudern muss eine fest montierte, hüfthohe Stange vorhanden sein. Der allgemeine Geräteeintrag für Klimmzugstangen erfasst die Höhe nicht. Vor Ort prüfen. Beim Schultertippen im Kniestütz bleiben die Knie im Gegensatz zur ursprünglichen Importanleitung am Boden.

### Altersvorschläge aus Migration 101

| Ab | Übungen |
| --- | --- |
| 6 | Beinrückseite im Sitz auf der Box, einarmiger Wanddruck, Beckenkippen, Vorneigung im Grätschsitz, seitliches Greifen zum Knie, Beinheben in Seitenlage |
| 8 | Kopf zur Seite neigen, Läuferdehnung, Handrücken dehnen, Brustkorb im Sitz drehen |
| 10 | Enger Liegestütz auf den Knien, kleiner Crunch, Knie öffnen mit Miniband, Beinheben im Sitz, Sternsprung mit Standpause, Ausfallschritte mit Kniehub |
| 12 | Fahrradcrunch, Beckenbrücke und Kniebeuge mit Miniband, hohen Stütz aufdrehen, Tempoläufe mit Gehpause |
| 14 | Liegestütz mit zwei Kniezügen, Seitstütz mit Beinheben |
| 16 | Klimmzug mit etwas breiterem Obergriff |

### Altersvorschläge aus Migration 106

| Ab | Übungen |
| --- | --- |
| 6 | Fußspitze im Sitz heranziehen, kleine Rückenrunde im Sitz, Wade an der Wand mit gebeugtem Knie, Froschwippe auf der Matte, Kniebeuge mit Wandkontakt |
| 8 | Kleine Schwimmbeinschläge in Bauchlage |
| 9 | Gesäßdehnung im Langsitz mit Drehung, Seitneigung im Sitz an der Wand, linker Haken als Schattenbewegung, diagonales Knietippen in Rückenlage |
| 10 | Rumpfdrehung im Sitz mit festen Füßen |
| 12 | Diagonaler Rückwärtsschritt, Krabbenstütz mit diagonalem Fußtippen sowie fünf Bandübungen für Bizeps, Frontheben, Schulterheben, Handgelenkbeugung und Handgelenkstreckung |
| 14 | Rückstütz mit kleinem Beinheben, Schulterdrücken im Stand mit leichtem Band |

Alle 20 Illustrationen liegen einzeln vor. Bei sieben Aufträgen ist die zusätzliche Beschreibung der Haltung im gespeicherten Prompt enthalten.

### Altersvorschläge aus Migration 110

| Ab | Übungen |
| --- | --- |
| 6 | Armbeugen in Seitenlage, überkreuz nach vorne greifen, Hüftknick zur Wand, diagonal zum Schienbein greifen, locker auf der Stelle traben |
| 8 | Kleine Sphinx auf den Unterarmen, Zurücklehnen im Langsitz mit Handstütz |
| 9 | Vom Beckenkippen zur kleinen Brücke |
| 10 | Kniebeuge im Schrittstand mit Wandstütz |
| 12 | Kompakter Crunch mit Kniezug, beidarmiger Bizepscurl mit Band |
| 14 | Hüftknick und vorgebeugtes Rudern mit Sandsack, Rückwärtsschritt und Kniebeuge bis zur Box mit Kettlebell, seitliches Armheben mit Band, Armbeugen mit Band im Obergriff, einarmiges Rudern mit Band unter dem Fuß |
| 16 | Hüftknick mit Kettlebell und Stützfuß, niedriger Aufstieg mit Kettlebell |

Alle 20 Karten haben eigene DE/EN-Anleitungen und je eine Illustration aus dem App-Prompt. Für die beiden diagonalen Greifbewegungen und das Traben wurden die Haltungen im gespeicherten Prompt präzisiert. Alle Bilder warten auf Einzelprüfung.
