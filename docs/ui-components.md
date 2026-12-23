# OCRCraft UI-Komponenten

OCRCraft bündelt Formulare, Karten, Symbole, Auswahlfelder und Navigation in eigenen React-Komponenten. Die Grundstile liegen in `src/components/ui/system.css`, Seitenaufbau und responsive Varianten in `src/components/ui/workspace.css`. Tailwind ergänzt die lokalen Stile durch Hilfsklassen.

> HyperUI dient als dokumentierte Tailwind-CSS-v4-Referenz. Verwendete Muster
> werden lokal übernommen und stehen unter dem [MIT-Lizenzhinweis](./hyperui-migration.md).

## Listen und Raster

`CatalogCollection` nutzt die volle Breite unter der Filterleiste. Das Attribut `size="wide"` gibt Trainings und Gruppen mehr Platz für ihre Aktionen. `CatalogEntry` ordnet Bild, Kategorie, Status, Titel, Kerndaten und Aktionen an. `CatalogPicture`, `CatalogAge`, `ActivityFacts` und `CatalogRisk` vereinheitlichen Vorschau, Altersangaben und Risiko. Fehlt die Vorschau, zeigt `CatalogPicture` das Symbol der Sammlung. `href` macht den Titel zum Direktlink.

Die Liste verwendet kompakte Zeilen. Die Raster zeigen je nach Platz mehrere Karten pro Zeile. In der Detailansicht stehen Bild und Inhalt bei ausreichender Breite nebeneinander. Bearbeitung und Bildprüfung öffnen sich über die volle Ergebnisbreite. Wesentliche Aktionen und Warnungen bleiben in allen Ansichten erreichbar. `OverviewLayout` merkt sich die Ansicht getrennt je Bereich.

## Seiten zusammenstellen

- `WorkspaceHeading` übernimmt Titel, Untertitel, Bereich, Symbol und Aktionen. `workspaceFor` wählt die Variante anhand der Route. Die Startseite nutzt `plain`, Übersichten nutzen `feature` und Detailseiten `compact`.
- `WorkspacePanel` kombiniert `SectionTitle` mit einem Inhaltsbereich. Titel, Erklärung, Symbol, Überschriftenebene und Aktionen sind austauschbar. `Shortcut` verbindet Dashboard und Hilfebereich. `StepTrack` markiert den aktuellen Schritt mit `aria-current`.
- `OverviewLayout` stellt die Ansicht für `ResultToolbar` bereit. Die Leiste sitzt unmittelbar bei den Ergebnissen. Über `actions` erhält sie bereichsspezifische Werkzeuge. Serverkomponenten liefern die Ergebnisliste weiterhin unabhängig vom Ansichtswechsel.
- `CatalogFilterPanel` nimmt normale Felder und optionale `extras` auf. Dialoge halten ausgewählte IDs als verdeckte Felder im Suchformular. Die Datenbank beschränkt die Ergebnismenge vor der Seiteneinteilung auf die ausgewählten IDs.
- `DataTable<Row>` benötigt eine Beschriftung, Zeilenschlüssel, Spalten mit Ausgabefunktionen, Daten und einen Leerzustand. Unter 61 rem verfügbarer Breite werden aus den Zeilen beschriftete Karten. Bedienelemente und Tabellenbeziehungen bleiben erhalten.

## Editoren und Dialoge

- `EditorSection` gruppiert zusätzliche Einstellungen mit einem aussagekräftigen Titel und Symbol. Geschlossene Abschnitte behalten ihre Formularwerte. Warnungen und Sicherheitsgrenzen bleiben außerhalb optionaler Bereiche.
- `FieldGrid` ordnet Felder nach der verfügbaren Breite an. `InputField`, `NumberField` und `CheckOption` verwenden native Eingaben. Für verknüpfte Fehler und Hinweise gibt es `FormField`. `Metric` liefert Wertepaarungen für Beschreibungslisten.
- `EditorActions` trennt Nebenaktionen vom Speichern. Im Dialog bleiben diese Aktionen bei ausreichender Höhe sichtbar. `Dialog` verwendet ein natives modales Fenster mit Fokus-Rückgabe. `ConfirmPopoverForm` und `ConfirmPopoverButton` senden über ein eigenes Formular nur die Werte der Bestätigung. Escape schließt das oberste Fenster.
- `PhaseHeading` zeigt die Phase mit Nummer und Dauer in Planung, Entwurf und gespeicherten Trainings. `StationFields` nutzt beim Hinzufügen und Bearbeiten dieselben Formate und zeigt die Hauptteil-Zuordnung nur im Hauptteil.

Stile für diese Bausteine liegen in `src/components/ui/editor.css`. Die Schritte für den Praxistest stehen in `e2e/editor-system.spec.ts`.

## Bausteine

| Verantwortung | Komponente | Verwendung |
| --- | --- | --- |
| Overlay / Popover | `Dialog`, `ExerciseFilterPopover` | Fokusfalle, Escape, Backdrop-Schließen, Scroll-Lock und Fokus-Rückgabe |
| Bildvorschau | `ImageLightbox` | Lupen-Overlay, zugängliche Großansicht, Escape-/Backdrop-Schließen und Fokus-Rückgabe |
| Form-Felder | `FormField`, `FieldHint`, `FormMessage`, `FormActions`, `PrimaryFormButton`, `formControlClass` | Explizite Labels, Pflichtmarkierung, touch-/tastaturfähige Hinweise, verknüpfte Fehler und konsistente Controls |
| Button-Adapter | `buttonClass`, `choiceButtonClass`, `buttonBaseClass`, `buttonVariantClass` | Gemeinsame Fokus-/Touch-/Statusregeln; `choiceButtonClass` stapelt Titel und Beschreibung von Auswahlkarten |
| Pagination | `CatalogResultCount`, `CatalogPagination` | URL-basierte Ergebniszähler; unter 1024 px bei mehreren Seiten fest erreichbare Navigation mit Inhalts-/Fokusabstand, am Desktop im Dokumentfluss |
| Katalogfilter | `CatalogFilterPanel`, `FilterBar`, `CatalogSearch`, `CatalogSelect`, `ArchiveSelect` | Mobil initial geschlossen, Desktop initial offen; DE/EN-Auslöser mit `aria-expanded`/`aria-controls`, angewendeter Filterzähler, erhaltene Formularwerte |
| Adminbereiche | `AdminTabs` | Benannte Linknavigation mit `aria-current`, URL-Navigation und responsivem Overflow |
| Sidebar | `CollapsibleSidebar` | persistierter Desktop-Zustand, beschriftete Toggle-Aktion und Hauptnavigation |
| Toast | `ToastProvider`, `useToast` | `aria-live`, Loading-/Erfolgs-/Info-/Fehlerzustände, Auto-Dismiss und manuelles Schließen |
| Feedback / Empty State | `Alert`, `EmptyState` | Semantische Hinweise und leere Zustände. `FormMessage` ist ein Alias von `Alert` |
| Route-Zustände | `AppLink`, `RouteError`, `RouteErrorContent` | DE/EN-Hinweis mit Spinner und Ziel, sicherer Retry ohne Datenbankabfrage im Fallback und unabhängiger globaler Fehlerzustand |
| Traineraktionen | `TrainingPresentationToolbar`, `TrainingPresentationControls` | Direkter Rückweg, Druckansicht, DE/EN-Druck-/Vollbildaktionen, Inline-Fehler und Zustand aus `fullscreenchange` |
| Planungsalter | `PlanningAgeField`, `PlanningAudienceField`, `MixedAgeOptions` | Gemeinsame Bereiche für 6–9, 9–14, Erwachsene und gemischte Gruppen. Die jüngste Person muss erkennbar sein. |
| Gruppengröße und Dauer | `PlanningSizeFields`, `PlanningCountField` | Einheitliche Grenzen und Beschriftungen. Manuelle Zahleneingabe bis zur gültigen Eingabe zulassen. Quick Create bietet Zeitvorgaben. |
| Planerwechsel | `PlanningTransfer`, `PlanningTransferProvider` | Nur Gruppenrahmen im aktuellen Tab übergeben. Vergleich und Bestätigung vor jeder Übernahme. |
| Eigene Einheit | `ManualEditor`, `MainPartProgrammingEditor` | Suche, Reihenfolge, Phasenzeiten, Pausen und Verlauf. Übungen anhand aktueller Katalog-IDs prüfen. |
| Speichern | `PlanningSaveButton`, `SavedTrainingNotice` | Prüfung vor dem Speichern, Wartezustand und Direktlink. Der bereits gespeicherte Stand lässt sich nicht erneut absenden. |
| Lokale Planung | `usePlanningRecovery`, `PlanningRecoveryNotice` | Eingaben und Auswahl explizit wiederherstellen, serverseitig prüfen, bei Verbindungsfehler erneut versuchen oder Sicherung verwerfen. |
| Gruppenstart | `GroupPlanningLink`, `GroupUnavailable` | Direkte Planung aus einer aktiven Gruppe und Rückweg bei fehlender Gruppe. |
| Builder-Einstieg | `BuilderWorkspace`, `BuilderSourcePicker`, `BuilderSources`, `SourceList` | Planungsweg und Browser-Zurück erhalten Eingaben. Vorlage und KI-Kontext teilen die beim Öffnen geladene Liste. |
| Trainingsnotizen | `TrainingNotes`, `presentTrainingNote`, `presentPlanningMessage` | Verständliche Anzeige exakt bekannter Systemtexte mit unverändertem Original in Erstellungsdetails; keine Änderungen an gespeicherten Daten oder Sicherheitsmeldungen |
| Fachliche Einstiegstexte | `GameCreationForm`, `MediaWorkflowCopy`, `MediaSearchInput` | DE/EN-Anleitung und Beschriftung ohne Änderungen an Spieltyp, Suchparametern oder Medienfreigabe |
| Cards | `Card`, `CardHeader`, `StatCard` | Lokale Karten-Grundform mit OCRCraft-Theme-Tokens; `Card` unterstützt semantisch `section`, `article` und `div` |

## Regeln für neue Screens

- Neue Kataloge kombinieren `CatalogFilterPanel`, `ResultToolbar`, `CatalogCollection` und `CatalogPagination`.
- `activeFilterCount` stammt aus den angewendeten, normalisierten Seitenfiltern; Seitenzahl, Seitengröße und Verwaltungsrückmeldungen zählen nicht mit. Einzelne Körperregionen/Facetten zählen jeweils einmal. Archiv-/Historienbereiche, die beim Reset erhalten bleiben, sind Ansichtsmodi und zählen nicht als rücksetzbare Filter.
- `FormField` enthält genau ein natives `input`, `select` oder `textarea`. Es erhält eine bestehende Control-ID oder vergibt eine stabile ID, verknüpft das Label und ergänzt `aria-describedby` um Hinweis-/Fehler-IDs. Vorhandene Beschreibungen und vom Aufrufer gesetzte Invalid-Zustände bleiben erhalten. Zusätzliche Layoutwrapper gehören außerhalb des Felds.
- `FieldHint` verwendet einen nativen Auto-Popover mit 44-px-Auslöser außerhalb des Labels. Touch, Enter und Leertaste öffnen; erneutes Auslösen, Escape oder Außenklick schließen. Die Position wird bei Öffnung, Scrollen und Resize an den Viewport angepasst. Styles liegen in `form-styles.ts`, das interaktive Feld in `form-field.tsx`; `form.tsx` bleibt kompatibler Einstiegspunkt.
- Dialoge werden nur für fokussierte Aufgaben geöffnet und geben den Fokus beim Schließen an das auslösende Element zurück.
- Interaktive Controls bleiben echte Buttons, Links, Inputs oder Selects und erhalten ein sichtbares Fokus-Styling.
- User-facing Texte bleiben standardmäßig Deutsch; neue Texte dürfen nicht als unübersetzbare technische Abkürzungen eingeführt werden.
- Serveraktionen bleiben in Route-/Service-Grenzen; UI-Komponenten führen keine DuckDB-Abfragen und keine Autorisierung aus.
- `globals.css` und semantische Tokens werden nicht durch CLI- oder Fremd-Theme-Updates überschrieben.
- Interne Navigation verwendet `AppLink`. Die aktuelle Seite bleibt beim Warten sichtbar. Nur der auslösende Link zeigt über `useLinkStatus` einen nicht blockierenden Hinweis mit Spinner und übersetztem Routenziel. `app/error.tsx` und die globale Fehlerseite verwenden Next.js 16.3 `retry()` zum erneuten Laden; erwartete Formular-/API-Fehler bleiben in ihren bestehenden Rückmeldungen. `global-error.tsx` stellt ein eigenes Dokument bereit und setzt keinen funktionierenden App-Provider voraus. Keine Exception-Texte, automatische Schreibwiederholungen oder Löschungen lokaler Backups im Fallback.
- Routentitel stammen aus `config/route-titles.ts`: vollständige deutsche Servermetadaten, nach Hydration DE/EN aus der Browser-Spracheinstellung. Die Titel benötigen keine zusätzliche Datenbankabfrage und enthalten keine Datensatznamen. Bei neuen Page-Routen Titel ergänzen und `routeMetadata` exportieren.
- Vollbildaktionen prüfen Ziel/API und behandeln abgelehnte Promises. Fehler bleiben direkt am Control im Vollbildziel sichtbar; globale Toasts außerhalb des Vollbildelements sind dafür ungeeignet. Der Browserzustand bestimmt `aria-pressed`; laufende Aktionen sind gegen Doppelklick geschützt. Rückweg und Drucken dürfen bei fehlendem Vollbild weiter funktionieren.
- Builder-Ansichten verwenden native Buttons mit `aria-pressed`/`aria-controls`, kein unvollständiges Tabs-Pattern. `planner=quick|detailed` ist ausdrücklich; ohne diese Auswahl öffnen bestehende `mode=ai|local`-/`source`-Links den detaillierten Weg, sonst startet der kompakte Weg. Die zweite Ansicht wird erst beim ersten Aufruf eingebunden. Danach bleiben beide Komponenten beim Wechsel und bei Browser-Zurück erhalten. Nach dem Neuladen steht die lokale Sicherung zur ausdrücklichen Wiederherstellung bereit.
- Trainingsnotizen verwenden ausschließlich eine exakte Liste bekannter automatisch erzeugter Texte zur Anzeigeanpassung. Eigene oder ergänzte Notizen bleiben wörtlich erhalten; keine Keyword-Heuristik und kein Zurückschreiben in die Datenbank. Die Erstellungsdetails sind im Druck ausgeblendet. Die Anpassung einer bekannten Informationsmeldung verändert weder Warnungsanzahl noch Schweregrade oder Validierung.

Die Accessibility- und Playwright-Gates in `e2e/` prüfen die wichtigsten Shell-, Fokus-, Dialog-, Tastatur- und responsiven Eigenschaften.


## Visuelles System 2026

Die Oberfläche richtet sich nach den häufigsten Aufgaben der Trainer.

- **Radius:** kleine Radien (`sm` bis `lg`) für Controls und Panels; Pillen bleiben Status/Avatar-Ausnahmen.
- **Dichte:** Seitenkopf, Sidebar, Filter, Karten und Training-Phasen sind auf Trainer-Workflows statt Marketing-Abstände optimiert; Touch-Ziele bleiben bei ca. 44 px.
- Rot kennzeichnet Primäraktionen, Blau ergänzt die neutralen Flächen. Beide Farbschemata nutzen dieselben semantischen Namen.
- **Phasen:** `--phase-warmup`, `--phase-main`, `--phase-cooldown` und ihre Soft-Varianten ersetzen generische Blau/Violett-Akzente.
- Die Arbeitsfläche ist maximal 1.500 px breit. Mobil sitzt die Hauptnavigation am unteren Bildschirmrand.

Die vollständigen Token- und Anwendungsregeln stehen in [`docs/design-system.md`](./design-system.md).

## Trainingsdruck

Die Trainings-Druckansicht nutzt einen eigenen lokal gekapselten Print-Stil in `training-print.module.css` und `session-sheet.module.css`, den Logo-/OCR-Masthead und die kompakte `TrainingPrintGuidance`. Traineransicht und ausführliche Druckansicht behalten `TrainingItemGuidance`; `expanded` öffnet dessen fachliche Disclosures für die vollständige Druckvorschau. Brandingfarben überschreiben keine globalen App-Tokens. [Druckumfang, Assetherkunft und Prüfablauf](./training-print-layout.md).


## Sprache und Formulare

- `getScreenCopy()` liest die Sprachwahl je Serveranfrage. `useScreenCopy()` folgt im Browser demselben Sprachzustand. Beim ersten Aufruf mit vorhandenem Browserprofil übernimmt die App die Sprachwahl in ein Cookie. Nach einem Wechsel aktualisiert der Router auch die Serveransicht.
- Für feste deutsche Oberflächentexte prüft TypeScript die Schlüssel von `ui.t(...)`. Bei vorgegebenen Beschriftungen aus Fachlisten behält `ui.label(...)` unbekannte Begriffe bei. Namen, Eingaben, fachliche Schlüssel und gespeicherte Trainings bleiben unverändert. Die Übersetzungsprüfung zählt Einträge beider Wörterbücher. Sie erkennt keine Lücken in freien Texten.
- `AuthPanel` bündelt Sprachwahl, Titel und Status für Anmeldung und Einrichtung. `Choice` stellt Schalter mit optionaler Erklärung und Tastaturbedienung bereit. `CompetitionStylePicker` zeigt Altersgrenze, Teamgröße und Ablauf in beiden Planern.
- `ProgrammingFields` und `PlanningCountField` teilen Beschriftung, Eingabegrenzen und Feldlogik zwischen Entwurf und gespeicherter Einheit. Nur das Speicherformular setzt die Feldnamen der Serveraktion. Bestehende Werte und die jeweiligen Vorgaben für Checkpoints bleiben erhalten.
- Der Dialog für Kopie und Kombination zeigt Teilnehmerzahl und jüngstes Alter zuerst. Unter **Ort und Material** lassen sich Gelände und Tagesmengen ändern. Ein leeres Mengenfeld übernimmt die bisherigen Grenzen. Null sperrt das Material. Jede Änderung erfordert eine neue Prüfung. Gespeichert wird nur mit passender Prüfsumme nach erneuter Servervalidierung.
