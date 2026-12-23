# Seitenwechsel und Ladezeiten

[Prüfberichte](../reviews/README.md) · [App-Prüfung](../reviews/app-review.md) · [Offene Aufgaben](../../plan.md)

## Messreihe nach Migration 140

Die letzte Messung ergab 162 ms im Median bis zur neuen Ansicht und 271 ms bis zur ersten bestätigten Bedienaktion. Beim langsamsten Wechsel vergingen 876 ms bis zur Ansicht. Die Unterschiede zwischen den Durchläufen lassen keinen allgemeinen Geschwindigkeitsgewinn erkennen.

Die Messungen verwenden die in [navigation-benchmark.spec.ts](../../e2e/navigation-benchmark.spec.ts) beschriebenen 28 Seitenwechsel. Für Zeitvergleiche dieselbe Datenbankkopie, dieselbe Pausenfolge und vergleichbare Systemlast verwenden. Rohdaten und Serverprotokolle gehören in `artifacts/`.

### Ausgangslage

Chromium im Produktionsbuild, je 28 Seitenwechsel über sieben Ziele. Gemessen wurde bis zum neuen Seitentitel mit aktiver Navigation und zusätzlich bis zum unmittelbar ausgeführten Ansichtswechsel. Auf der Startseite entfällt der zweite Schritt. Die Stichproben messen keine Kaltkompilierung im Entwicklungsmodus.

| Lauf | Median bis zum Ziel | Median einschließlich Aktion | Langsamste Aktion einschließlich Wechsel |
| --- | ---: | ---: | ---: |
| Gesamtprüfung | 303 ms | 422 ms | Medien 3.299 ms |
| Wiederholung | 486 ms | 708 ms | Medien 3.921 ms |
| Bildwarteschlange auf Abruf | 673 ms | 1.011 ms | Übungen 7.161 ms |

Beim langsamsten Medienwechsel der Wiederholung brauchte die Seitenanfrage 2.982 ms. Gzip war bei großen Antwortseiten wirksam. Im dritten Lauf nach dem Aufschieben der Bildwarteschlange lag das Maximum im Medienkatalog bei 2.730 ms einschließlich Aktion. Die Bibliothek erreichte nach 2,7 Sekunden Lesepause 5.940 ms bis zum Ziel und weitere 1.221 ms bis zur Ansichtsänderung. Davon entfielen 4.991 ms auf die Seitenanfrage bei rund 29 kB komprimierter Antwort. Auch die Startseite benötigte einmal 3.330 ms. Die stark schwankende Systemlast lässt keinen verlässlichen Vorher-nachher-Vergleich zu. Die weitere Messung sollte die Wartezeit auf die Datenbank, den Verbindungsaufbau, einzelne Katalogabfragen und das Einlesen von Bildern getrennt ausweisen. Ein schnellerer Planer allein erklärt die Navigation nicht.

### Wiederverwendung der Datenbankverbindung

Je ein Durchlauf vor und nach den Änderungen mit 28 Wechseln in Chromium, einer isolierten Kopie der Startdatei und identischer Pausenfolge. Angaben in Millisekunden. Die letzte Spalte misst ab Klick bis zur Bestätigung des ersten Ansichtswechsels auf der Zielseite. Für die Startseite endet die Messung mit der Ansicht.

| Bereich | Median Ansicht vorher → nachher | Maximum Ansicht vorher → nachher | Median bis Aktion vorher → nachher |
| --- | ---: | ---: | ---: |
| Alle | 151 → 155 | 1.039 → 740 | 221 → 279 |
| Übungen | 409 → 263 | 898 → 413 | 697 → 658 |
| Medien | 192 → 151 | 252 → 254 | 504 → 539 |

Der Webprozess hält die Verbindung bei laufenden Anfragen maximal 24 statt 18 Sekunden. Die Leerlauffrist bleibt bei 12 Sekunden. Im Vergleich waren zwei statt drei Öffnungen nötig. Die zweite Öffnung dauerte 586 ms und fiel mit dem langsamsten Wechsel zu den Hindernissen zusammen. Wartungsprozesse können länger auf die Datei warten. Die Stichprobe belegt keine generelle Beschleunigung. Im Entwicklungsmodus mit derselben Pausenfolge lag der Median der ersten sieben Wechsel bei 1.077 ms, der folgenden 21 bei 400 ms. Die erste Übungsansicht benötigte 1.869 ms, bis zur ersten bestätigten Aktion 2.416 ms. Die beiden nächsten Datenbanköffnungen mit 634 und 658 ms fielen mit Wechseln zu Trainings und Spielen zusammen. Die zuvor beobachteten drei Sekunden ließen sich in diesem Durchlauf nicht reproduzieren. Auch das Rendern und Interaktivwerden der Übungskarten bleibt zu prüfen.

### Nach der Aufteilung der Prüflisten

Produktionsbuild mit derselben Pausenfolge und 28 Wechseln in Chromium, jeweils ein Durchlauf. Vorher bezieht sich auf den letzten Stand der obigen Messreihe.

| Messwert in ms | Vorher | Jetzt |
| --- | ---: | ---: |
| Median bis zur Ansicht | 155 | 162 |
| Maximum bis zur Ansicht | 740 | 876 |
| Median bis zur ersten Bedienaktion | 279 | 271 |
| Median bis zur ersten Bedienaktion bei Übungen | 658 | 575 |
| Median bis zur ersten Bedienaktion bei Medien | 539 | 521 |

Beim langsamsten Wechsel zur Übungsbibliothek vergingen insgesamt 1.340 ms bis zur bestätigten Aktion. Die Datenbank öffnete zweimal in 427 und 610 ms. Die Stichprobe zeigt keine zuverlässige Verbesserung über alle Seiten. Der Entwicklungslauf wurde in dieser Nachprüfung nicht wiederholt.

### Auswahl für den Planer

Der Planer holt die aktuellen Freigabesperren vor der Detailabfrage. Bei einem Outdoor-Profil für Erwachsene lieferte die Abfrage zuvor 893 Datensätze, danach 183. Bei gemischten Gruppen ab sechs Jahren waren es 106 und danach 21. Die Inhalte der jeweils zulässigen Ergebnismengen waren identisch. Bei acht Stichproben je Profil auf der Startkopie sank der Median der Abfragezeit für Erwachsene von 356 auf rund 220 ms. Für 6+ lag sie bei 170 bzw. 181 ms. Die Messung umfasst die Detailabfrage mit bereits ermittelter Sperrliste. Material und Vereinsregeln können die Auswahl anschließend weiter reduzieren.

## Frühere Messungen

Die erste Messung erfolgte am 8. November 2026 unter Windows mit Next.js 16.3.5. Die folgenden Abschnitte dokumentieren frühere Entwicklungsstände einschließlich der [Umstellung auf Next.js 16.5.3](#navigation-und-kompression-mit-nextjs-1653).

### Ursache und Änderung

Die lange Next-Anzeige „Rendering“ enthielt vor allem Datenbankarbeit: Die modulgebundene Startinitialisierung ging bei HMR verloren. Der automatische Import durchlief auch bereits bekannte Datensätze der rund 17 MB großen Quelldatei erneut. Zusätzlich öffnete und schloss jede Repository-Abfrage die DuckDB-Datei separat; ein Öffnen kostete hier rund 0,5 Sekunden.

- Die Startinitialisierung wird pro absolutem Datenbankpfad, Umgebung und Importkonfiguration im Prozess geteilt und überlebt HMR. Fehlgeschlagene Starts bleiben wiederholbar; Restore und Reseed invalidieren den Zustand.
- Automatisches Seeding ermittelt vorhandene Quellen einmal und importiert nur fehlende Datensätze. Der explizite Import über `npm run exercise:import:hasaneyldrm` behält die Anreicherung und Medienabstimmung bestehender Datensätze.
- Migrationen lesen nur noch ausstehende SQL-Dateien ein.
- Wartende Datenbankoperationen teilen kurzzeitig eine Verbindung, laufen weiterhin seriell und behalten die dateibasierte Prozesssperre. Die Verbindung wird bei Fehlern und nach einer begrenzten Zahl von Operationen geschlossen. Es bleibt keine dauerhaft offene Verbindung zurück.
- Jeder Callback behält seinen eigenen asynchronen Anfragekontext einschließlich Authentifizierung/Headers/Cookies. Weder Ergebnisse noch Benutzerrechte werden global gecacht.

Nach dieser Änderung den laufenden Dev-Server einmal neu starten. Neue Migrationen oder Änderungen am Bootstrap erfordern ebenfalls einen Neustart; normale Seitenänderungen können weiterhin HMR verwenden. Externe Änderungen an der Datenbank außerhalb der App erfordern einen Neustart zur erneuten Startvalidierung.

### Messung

Isolierte Kopien derselben bereits befüllten Testdatenbank, automatischer externer Import aktiviert. Gemessen wurde die vollständige lokale HTTP-Antwort von `next dev`, einschließlich serverseitiger Arbeit; keine Browser-Hydration. Einzelmessungen, keine Perzentile oder garantierten Grenzwerte. „Erster Request“ bezeichnet einen neuen Serverprozess mit vorhandener `.next`-Entwicklungsablage, keinen vollständig leeren Compiler-Cache.

| Vorgang | Vorher | Nachher |
| --- | ---: | ---: |
| Datenbank-Startinitialisierung (separater Probeprozess) | 30.511 ms | 1.379 ms |
| Quick Create, erster Request | 39.105 ms | 2.711 ms |
| Quick Create, wiederholter Request | 2.372 ms | 923 ms |
| Dashboard nach Quick Create | 1.576 ms | 1.284 ms |
| Rückkehr zu Quick Create | 2.329 ms | 909 ms |

Ein zusätzlicher HMR-Request nach Änderung des Readiness-Moduls benötigte 2.069 ms, davon laut Dev-Log 878 ms Anwendungsarbeit; der vollständige Import wurde nicht erneut ausgeführt. Die Rohmessungen liegen lokal unter `artifacts/page-performance/` (ignorierte Prüfartefakte). Die Arbeitsdatenbank wurde für diese Messungen nicht verändert.

### Regressionen

Unit-Tests prüfen serielle Ausführung, begrenzte Batches, Freigabe nach Fehlern, Wiederholung nach Öffnungsfehlern, Ablehnung verschachtelter Operationen und getrennte Anfragekontexte. Weitere Tests prüfen HMR-Wiederverwendung, Invalidierung, erneuten Start nach Fehlern sowie automatische Imports bei vollständig und teilweise vorhandenen Quellen.

Verifiziert: 352 Tests in 97 Dateien, Typecheck, Produktionsbuild, Architektur- und UI-Gate. Sieben gezielte Playwright-Regressionen prüfen Builder-/Quick-Planner-/Quick-Create-Wiederherstellung, echte Trainingsspeicherung sowie ungültige und nicht verfügbare lokale Speicherung. Lint meldet keine Fehler; die bereits vorhandene Warnung zum ungenutzten `index` in `training-excel-service.ts` bleibt bestehen. Die vollständige E2E-Suite wurde für diese Änderung nicht erneut ausgeführt.

Bei langsamer interner Linknavigation bleibt die aktuelle Seite sichtbar. `AppLink` zeigt das Ziel über `useLinkStatus` als kleinen Hinweis mit Spinner. `e2e/route-recovery.spec.ts` prüft Warten, Fehler, Wiederholen und die lokale Eingabesicherung getrennt. Für SQL-, Render- und Hydrationskosten gilt weiterhin das Messverfahren oben.

### Builder beim ersten Aufruf

Die kompakte Ansicht initialisiert den detaillierten Editor erst beim ersten Wechsel. Beide bleiben danach für Zurück und Vorwärts erhalten. Die Liste mit bis zu 60 früheren Einheiten entfällt aus dem initialen Serveraufruf. Vorlage und KI-Auswahl teilen sich eine Anfrage an `/api/training/sources`, sobald eine Liste geöffnet wird. Beim direkten Aufruf einer Quelle ist die Liste bereits offen. Bei Fehlern kann der Trainer den Abruf separat wiederholen.

`e2e/builder-entry.spec.ts` prüft den Zeitpunkt der Anfrage, den Fehlerfall und die gemeinsame Nutzung der Antwort. Die Tabelle oben bezieht sich auf die frühere Datenbankoptimierung. Für den neuen Builder liegt noch kein vergleichbarer Zeitmesswert vor. Bei längeren Browserläufen meldete Node eine erhöhte Zahl an `drain`-Listenern am Gzip-Stream. Mit Node und `--trace-warnings` ließ sich die Meldung auch beim gemeinsamen Lauf von `content-review.spec.ts` und `manual-planning.spec.ts` im Produktionsbuild reproduzieren. Der Stack führt von Next.js 16.3.5 über `app-page.runtime.prod.js` und `ServerResponse.once` zur eingebauten Kompression in `next/dist/compiled/compression/index.js`. Dabei wurden elf Listener am selben Gzip-Stream registriert. Die Meldung allein belegt weder dauerhaftes Speicherwachstum noch die Ursache langsamer Entwicklungsläufe. Die Folgemessung unten erfasst Antwortgrößen, Rückstau und Speicher. Die Warnschwelle bleibt unverändert.

### Navigation nach der Umstellung

Im angemeldeten Chromium unter `next dev` sank der Median für 16 vergleichbare interne Linkwechsel von 1.984 auf 401 ms. Der langsamste Wechsel sank von 4.604 auf 1.050 ms. Gemessen wurde vom Klick bis zur Zieladresse mit Überschrift und zwei weiteren Animationsframes, mit kurzen Pausen von 350 ms und Bildschirmaufnahmen. Bei 2,7 s Pause lagen fünf weitere Wechsel im Median bei 886 ms. Die Messung erfasst weder eine garantierte Kaltstartzeit noch die erste nutzbare Eingabe.

In der Entwicklung bleibt die Datenbankverbindung nach einem Zugriff kurz verfügbar. Die Dateisperre schützt den Zugriff weiterhin. Kataloge und Medien laden kleinere Seiten, Verwaltungsberichte werden bei Bedarf aufgerufen. Die Folgemessung zur Kompression steht unten.


### Navigation mit den gemeinsamen Editoren

Gemessen in Chromium bei 1440 × 950 Pixeln. Ein Durchlauf besucht über die Seitenleiste viermal Training, Gruppen, Übungen, Spiele, Hindernisse, Medien und Dashboard. Die Pausen vor dem Klick betragen je Runde 0, 400, 2700 und 400 ms. Die erste Messung endet, sobald Adresse, aktive Navigation und geänderte Überschrift vorliegen. Auf den sechs Übersichten folgt ein Klick auf Liste mit Prüfung der aktiven Ansicht. Danach wird die kleine Rasteransicht wiederhergestellt. Die Zeiten umfassen die Browserautomation. Sie messen keinen Kaltstart mit leerem Compiler-Cache.

| Messwert in ms | Entwicklung vorher | Entwicklung zuletzt | Produktion vorher | Produktion zuletzt |
| --- | ---: | ---: | ---: | ---: |
| Median, 28 Seitenwechsel | 455 | 296 | 762 | 109 |
| Median, 7 Wechsel nach 2,7 s Pause | 826 | 309 | 926 | 144 |
| Median, 24 anschließende Listenwechsel | 68 | 66 | 75 | 62 |
| Langsamster Seitenwechsel | 1833 | 1051 | 2413 | 891 |

Die Entwicklung nutzte den lokalen Datenbestand, die Produktion pro Lauf eine neue Testkopie der Startdatenbank. Nur Werte innerhalb einer Umgebung vergleichen. Für die Produktion wurde der zweite Referenzlauf verwendet. Der erste lief zeitweise parallel zu anderen Messungen. Sein Median betrug 838 ms. Die Ergebnisse variieren unter Last. Im ersten Durchlauf nach der Änderung betrugen die Mediane 674 ms in der Entwicklung und 135 ms in der Produktion. Bei einzelnen Wechseln auf Übungen bzw. Spiele entfielen 2856 von 3212 ms und 2832 von 2955 ms auf die Serveranfrage. Diese Messreihe allein trennt Verbindungsaufbau und Abfragezeit noch nicht.

- Die Dateisperre und die serielle Ausführung bleiben erhalten. In dieser früheren Messung wartete ein Batch höchstens vier Sekunden auf weitere Arbeit. Nach 32 Operationen oder einem Zeitbudget von sechs Sekunden wurde die Verbindung nach der laufenden Operation freigegeben. Wartung kann die Wartezeit weiterhin abbrechen. Die Wiederverwendung ist pro Prozess und Dateipfad begrenzt. Andere Prozesse können währenddessen auf die Dateisperre warten.
- Medien laden die Speicherinventur erst über **Medien-Wartung → Speicher prüfen** oder nach der Bereinigung. Die Aktion prüft den Bestand vor einer Löschung erneut.
- Node meldete während der längeren Browserprüfung erneut elf `drain`-Listener auf einem Gzip-Stream. Die Messung belegt keinen Zusammenhang zwischen dieser Meldung und einzelnen langsamen Serveranfragen.

Reproduktion des Produktionslaufs nach dem Build in PowerShell mit `$env:OCRCRAFT_BENCHMARK='1'` und `npx playwright test e2e/navigation-benchmark.spec.ts --trace=off`. Die Datei `navigation.json` im Playwright-Ergebnisordner enthält je Ziel die Zeiten und, soweit vom Browser geliefert, die RSC-Anfragedauer und die komprimierte und entpackte Antwortgröße. Lokale Vergleichsdaten liegen unter `artifacts/app-review/`.


### Navigation und Kompression mit Next.js 16.5.3

#### Wo die Wartezeit entsteht

Mit `$env:OCRCRAFT_TRACE_DB='1'` vor dem Serverstart protokolliert die App Dateisperre, Öffnen und Schließen der Verbindung, Wartezeit bis zur Ausführung und Laufzeit der Abfrage. Die Wartezeit kann den Verbindungsaufbau einschließen. Zeiten deshalb nicht summieren. Nach der Diagnose die Variable entfernen und den Server neu starten.

Während eines langsamen Entwicklungslaufs dauerte die Dateisperre 2 ms und der Verbindungsaufbau 3.726 ms. Parallel lief die Kompilierung der Statusroute. Die Statusabfrage wartete 3.735 ms. Der gleichzeitige Aufruf von Training brauchte 4,4 Sekunden, davon rund 1,4 Sekunden in Next.js und 3 Sekunden im Anwendungscode. Beim Aufruf von Gruppen dauerte das Öffnen einmal 5.983 ms. Im warmen Vergleich lagen die Öffnungen derselben Datei noch bei 515 bis 902 ms. Das erklärt einen Teil der Spitzen. Compilerlast, Dateizugriff und Datenbestand variieren.

Der Webprozess hält die Verbindung höchstens 12 Sekunden im Leerlauf. Nach 18 Sekunden ab dem Öffnen oder 256 Operationen endet die Wiederverwendung nach der laufenden Operation. Tests und Skripte warten nicht auf Folgearbeit. Die Ausführung bleibt seriell. Wartung im selben Prozess kann die Freigabe anfordern. Andere Prozesse können währenddessen auf die Dateisperre warten. Der Timeout beträgt 30 Sekunden.

Die Kopfzeile fragt nur Zähler ab. Sie bleiben im Tab für denselben Benutzer bei aktiven Aufträgen fünf Sekunden und sonst 30 Sekunden gültig. Der Dialog lädt die Details beim Öffnen neu.

#### Kompression

Next.js 16.3.5 registrierte bei Rückstau wiederholt Listener über `ServerResponse.once`. Die Kompressionsschicht leitete den Aufruf an den Gzip-Stream weiter. Next.js 16.5.3 verwendet in `pipe-readable` einen einzelnen Listener für die Antwort. Die Kompression bleibt aktiv und das Listener-Limit unverändert.

Der Lauf mit `npx playwright test e2e/screen-language.spec.ts -g "large streamed" --repeat-each=5 --trace=off` im Produktionsbuild lieferte zehn HTML-Antworten mit `content-encoding: gzip`. Bei der Medienliste mit 48 Einträgen kamen rund 38,6 kB für 784 kB HTML an. Bei 80 Übungen waren es 146,6 kB für 1,89 MB HTML. Keine erneute Gzip-Warnung.

Eine temporäre Node-Messung am Ereignis `http.server.response.finish` erfasste den Prozessspeicher. Der belegte JS-Heap lag bei 67 bis 112 MB und am Ende bei 75 MB. Der residente Prozessspeicher lag zwischen 357 und 522 MB und am Ende bei 451 MB. Bei 60 beobachteten Streams mit Rückstau traten bis zu drei `drain`-Ereignisse auf, jeweils mit höchstens einem Listener. Diese Stichprobe erlaubt keine Aussage über den Speicherverbrauch im Dauerbetrieb.


#### Vergleich nach dem Umbau

Dieselben sieben Ziele und vier Pausenfolgen wie oben, je 28 Wechsel im bereits gestarteten Browser. Die Entwicklung lief mit lokalem Datenbestand und aktivierter Zeitmessung. Der Produktionslauf nutzte eine Testkopie. Der erste Aufruf nach dem Start des Compilers ist hier nicht enthalten.

| Zeit in ms | Entwicklung | Produktion |
| --- | ---: | ---: |
| Median | 323 | 92 |
| 90. Perzentil | 584 | 273 |
| Langsamster Wechsel | 923 | 474 |
| Median nach 2,7 s Pause | 327 | 81 |
| Median der 24 anschließenden Listenwechsel | 60 | 55 |

In der Entwicklung benötigten die drei Verbindungsöffnungen 431 bis 453 ms, die vier Abfragen der Medienliste 13 bis 17 ms und die vier Dashboard-Abfragen nach den Klicks 47 bis 69 ms. Zwei Anfragen für Aufgabenzähler benötigten 16 und 17 ms. Beim letzten Dashboard-Wechsel wartete die Abfrage 438 ms vor den 64 ms Ausführungszeit. Auch mit kurzer Abfrage kann eine Verbindungspause den Wechsel spürbar verlängern. Die Messwerte sind Stichproben.
