# Prüfberichte und Arbeitsunterlagen

Die [offenen Aufgaben](../../plan.md) stehen in der Reihenfolge ihrer Bearbeitung. Für eine konkrete Einheit gelten die aktuellen Freigaben, der nutzbare Bestand und die Prüfung vor Ort.

## Training vorbereiten

| Aufgabe | Unterlage |
| --- | --- |
| Gruppen, Aufbauten, Material und Aufsicht vor Ort erfassen | [Leerer Prüfbogen mit 16 Stationsvorschlägen](../training/field-check.md) |
| Die vier Vereinspläne mit Altersgrenzen und Bildern abgleichen | [Vereinspläne und Hindernisse](../training/club-sheets.md) |
| Eine importierte Übung prüfen oder eine Zusammenführung nachvollziehen | [Importübersicht und Migrationsverzeichnis](../catalog/outdoor-imports.md) |
| Bedienung und Trainingsabläufe mit Trainern abnehmen | [App-Prüfung](./app-review.md) und [Aufgaben für Trainer](./app-review.md#abnahme-mit-trainern) |
| Ladezeiten und erste bedienbare Aktion vergleichen | [Messreihen zur Navigation](../performance/navigation.md) |

## Übungen nachschlagen

- [Eigengewicht, Stütz und Hang](../catalog/bodyweight.md) · Migrationen 113–118
- [Bänder, Gleichgewicht und tragbare Lasten](../catalog/equipment.md) · Migrationen 119–123
- [Freie Gewichte](../catalog/free-weights.md) · Migrationen 125–130
- [Studio, Maschinen und Kabelzüge](../catalog/gym.md) · Migrationen 131–138

## Archiv und lokale Berichte

Die [Medienprüfung vom 8. November 2026](./archive/2026-11-08/README.md) enthält die Befunde zu 42 Dateien, die zugehörigen Prüfsummen und den Abschlussnachweis zur technischen Bereinigung. Eine fachliche oder rechtliche Freigabe wurde damit nicht erteilt.

Im Repository bleiben die Prüfkriterien, Entscheidungen, Quellen und datierten Nachweise. Für die Wiederholung der Prüfung gibt es folgende lokale Ausgaben.

| Zweck | Aufruf oder Ablage |
| --- | --- |
| Aktueller Katalog, Bildzuordnungen und Dubletten | `npm run data:audit-startup` erzeugt Berichte unter `artifacts/startup-catalog-audit/`. |
| Bildaufträge und Prüfexport | `npm run exercise:images:codex-tasks` und `npm run exercise:images:codex-review` |
| Ausgefüllte Prüfbögen und lokale Bestandslisten | `artifacts/field-review/` |
| Weitere generierte Berichte | `artifacts/reviews/` |

Bildpfade in den Katalogtabellen beziehen sich auf die lokale Installation. Sie dienen der Zuordnung, auch wenn die Bilddatei nicht auf GitHub liegt.
