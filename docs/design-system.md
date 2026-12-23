# OCRCraft Design System

Die lokalen Bausteine und Stile liegen in `src/components/ui`. Die hellen und dunklen Farbwerte stehen in `src/app/globals.css`.

## Designrichtung

OCRCraft ist eine Arbeitsanwendung für Trainer, kein Marketing-Dashboard. Die Oberfläche soll dicht, schnell scannbar und sportlich-präzise wirken.

- kleine bis mittlere Radien statt weicher Bubble-UI;
- geringe, aber klare Abstände;
- Light Mode mit hellen neutralen Flächen;
- Dunkelmodus mit abgestuften dunklen Flächen
- Rot für Erstellung und wichtige Primäraktionen
- Blau für ergänzende Aktionen
- Statusfarben sparsam und niemals als alleiniger Informationsträger;
- subtile Linien, Layer und Schatten statt großer schwebender Karten.

## Semantische Tokens

Die maßgebliche Quelle ist `src/app/globals.css`.

| Zweck | Token |
| --- | --- |
| Seitenfläche | `--background` |
| Standardpanel | `--surface` |
| erhöhte Fläche | `--surface-elevated` |
| Sekundärfläche | `--surface-subtle` |
| Text | `--foreground` / `--muted` |
| Linien | `--border` / `--border-strong` |
| Brand / Create | `--brand`, `--brand-strong`, `--brand-soft` |
| Training / Progress | `--accent`, `--accent-strong`, `--accent-soft` |
| Fokus | `--focus` |
| Warm-up | `--phase-warmup`, `--phase-warmup-soft` |
| Hauptteil | `--phase-main`, `--phase-main-soft` |
| Cooldown | `--phase-cooldown`, `--phase-cooldown-soft` |

Direkte Hex-Farben gehören nicht in Fachseiten, wenn ein semantischer Token existiert.

## Radius

Tailwind-Radien werden zentral über `@theme` verkleinert.

- Controls: `rounded-md`
- Panels/Cards/Dialoge: `rounded-lg`
- kleine Labels: `rounded-sm`
- `rounded-full` nur für Avatare, echte Status-Pills oder kreisförmige Icons

Neue Fachseiten sollen `rounded-xl` und `rounded-2xl` nicht als Standardcontainer verwenden.

## Dichte und Spacing

- Main-Content: Desktop `p-5`, Tablet `p-4`, Mobile `p-3`
- typische Panel-Paddings: `p-3` bis `p-4`
- typische Grid-Gaps: `gap-2` bis `gap-4`
- Section-Abstände: bevorzugt `mt-4` bis `mt-5`
- Controls bleiben für Touch/Kbd in der Regel mindestens `min-h-11`

Dichte wird durch weniger Leerraum erreicht, nicht durch zu kleine Bedienelemente.

## Komponenten

### Buttons

`buttonClass()` in `src/components/ui/form-styles.ts` ist die zentrale Button-Grundform.

- `primary` für Erstellen und Speichern, mit `--brand-foreground` auf `--brand`
- `accent` für Aktionen wie „Training starten“
- `secondary`: neutrale Fläche
- `danger`: destruktiv
- `ghost`: geringe visuelle Priorität

### Arbeitsbereiche

Die Übersichten greifen das OCR-Motiv der Startseite auf. Unterseiten mit langen Titeln erhalten einen kompakten Kopf. Die Route bestimmt die Standarddarstellung. Der Aktionsbereich bleibt unabhängig vom Titel und nimmt Links, Schaltflächen oder Dialogauslöser auf.

Die Suche steht über der Sammlung. Filterfelder bleiben beim Ein- und Ausklappen montiert. Der Ansichtswechsel steht neben der Trefferzahl. Auf kleinen Bildschirmen entfallen ergänzende Statistiken in dieser Leiste. Altersangaben, Risikostufen und Prüfhinweise bleiben direkt am Eintrag.

Für Formulare und Detailansichten gibt es `WorkspacePanel` und `SectionTitle`. Die [Komponentenübersicht](./ui-components.md) beschreibt die Parameter und die Zusammensetzung.

### Cards

`Card` ist die Standardfläche. Karten erhalten keine zusätzlichen großen Radien. `CardHeader` nutzt `.ui-kicker` für kleine, präzise Eyebrows.

### Training-Phasen

Phasen verwenden semantische Farben und Soft-Flächen:

- Warm-up: Grün/Teal
- Hauptteil in Rot
- Cooldown in Blau

Die Phase bleibt zusätzlich durch Text beschriftet; Farbe ist nie das einzige Signal.

### AppShell

- Die dunkelblaue Navigation ist am Desktop 14,5 rem breit und eingeklappt 4,75 rem.
- Der Inhaltsbereich hat maximal 1.500 px Breite.
- Mobil bietet die untere Leiste direkte Ziele und Zugang zu den weiteren Bereichen.
- Profil, Sprache, Farbschema und Abmeldung gehören in den kompakten Seitenkopf.

## Neue Screens

1. Erst semantische Tokens und lokale UI-Komponenten verwenden.
2. Wiederkehrende Markups in `src/components/ui/*` bzw. klaren Feature-Komponenten bündeln.
3. Keine separate Fremd-Theme-Schicht einführen.
4. Light, Dark, Tastatur, Touch und mobile Breite prüfen.
5. Trainer-Workflow und Sicherheitsinformationen vor Dekoration priorisieren.

## HyperUI-Abgrenzung

HyperUI ist MIT-lizenziert und wird ausschließlich als Referenz/Markup-Inspiration verwendet. OCRCraft lädt keine HyperUI-Runtime und installiert kein HyperUI-Paket. Fachkomponenten, Tokens und Verhalten bleiben projektintern. Die frühere Übergangskompatibilität für direkte `bg-white`-/Hex-Farbklassen ist entfernt; der UI-Gate verhindert deren Rückkehr.


### Auswahlkarten und Typografie

- Mehrzeilige Titel-/Beschreibungsoptionen verwenden `choiceButtonClass` für vertikale Ausrichtung; `buttonClass` ist für normale horizontale Aktionen vorgesehen.
- Die gemeinsame Button-Basis zeichnet einen sichtbaren 2-px-Fokus mit Abstand. Varianten dürfen diesen Fokus nicht unterdrücken.
- Globale unlayered `font: inherit`-Resets an Controls/Links überschreiben Tailwind-Utilities und sind zu vermeiden; Preflight übernimmt die Normalisierung.
- Einzeilige Felder verwenden `formControlClass`; lokale Kopien von Border-/Höhen-/Fokusklassen werden schrittweise ersetzt.
