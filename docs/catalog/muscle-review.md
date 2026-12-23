# Muskelzuordnung der 30 Importe mit unterschiedlichen Quellenangaben

[Importübersicht](./outdoor-imports.md) · [Arbeitsplan](../../plan.md) · [Migration 141](../../src/server/db/migrations/141_import_muscle_review.sql)

Die Prüfung folgt der beschriebenen Vereinsvariante. Bei 27 Karten bleiben die bisherigen Regionen bestehen. Drei Korrekturen betreffen die klassische Kniestreckung im Sitz und zwei Varianten des Klimmzugs. Die Quellenangaben bleiben erhalten. Deshalb zählt der Audit weiterhin 30 Unterschiede zwischen den Importquellen. Die Zuordnung ersetzt keine Trainerfreigabe. Lokal bearbeitete Zuordnungen haben Vorrang.

Für die Kniestreckung dient der Abschnitt „Leg Extensions“ im [Übungsprogramm der AAOS](https://www.orthoinfo.org/bodypart/kneelower-leg/knee-conditioning-program/) als Vergleich. Für die Klimmzüge wurde die [Untersuchung zu Griffvarianten](https://pubmed.ncbi.nlm.nih.gov/28011412/) herangezogen. Die Spalten verwenden die Regionsschlüssel der App.

| Vereinsvariante | Angaben der Quellen | Primär | Sekundär | Entscheidung und Begründung |
| --- | --- | --- | --- | --- |
| Vorbeuge mit weichen Knien | glutes, spine | hamstrings | calves, hips | Die Hüftbeuge mit weichen Knien dehnt die Oberschenkelrückseite. Keine aktive Rückenstreckung. |
| Oberschenkelvorderseite in Bauchlage dehnen | abs, quads | quadriceps | hip-flexors | Die Ferse wird in Bauchlage herangeführt. Der vordere Oberschenkel ist das Dehnziel. |
| Kleine Beckenbrücke auf den Fersen | abs, glutes | glutes | core, hamstrings | Die Hüfte hebt sich über die Fersen. Der Rumpf stabilisiert. |
| Knie öffnen im Sitz mit Miniband | abductors, glutes | glutes | hips | Beim Öffnen der Knie gegen das Band decken Gesäß und Hüftregion die Abduktion ab. |
| Beinheben im Sitz auf der Box | abs, hamstrings | quadriceps | core, hip-flexors | **Korrektur.** Die Oberschenkel bleiben auf der Box. Das aktive Strecken der Knie macht den Quadrizeps zum Hauptziel. Hüftbeuger bleiben sekundär. |
| Kniebeuge mit einer Kurzhantel vor der Brust | glutes, quads | quadriceps | core, glutes, upper-back | Die Knie strecken sich aus der Beuge. Gesäß und Rumpf unterstützen den Aufstieg. |
| Klimmzug im Parallelgriff | lats, upper back | lats | biceps, core, forearms-grip, upper-back | **Korrektur.** Beim Zug aus dem aktiven Hang unterstützen oberer Rücken und Rumpf die Armbewegung und Körperkontrolle. |
| Seitstütz mit Beinheben | abductors, adductors | obliques | glutes, shoulders | Im Seitstütz stabilisiert die seitliche Bauchmuskulatur. Das obere Bein wird abgespreizt, nicht herangezogen. |
| Kniebeuge mit Brustgriff am Sandsack und Zwischenhalt | glutes, quads | quadriceps | core, glutes, upper-back | Kniestreckung nach der Pause mit Unterstützung durch Gesäß und Rumpf. |
| Vorwärtsausfallschritt mit Sandsack im Brustgriff | glutes, quads | quadriceps | core, glutes | Das vordere Bein drückt den Körper zurück. Das Gesäß unterstützt die Hüftstreckung. |
| Bankdrücken mit Kurzhanteln im Neutralgriff | pectorals, triceps | chest | shoulders, triceps | Brustdrücken mit engem Ellbogenweg. Der Trizeps unterstützt die Streckung. |
| Schulterdrücken im Sitzen mit zwei Kurzhanteln | delts, triceps | shoulders | core, triceps | Beim Überkopfdrücken führen die Schultern. Der Trizeps streckt die Ellbogen. |
| Niedriger Aufstieg mit Kettlebell | glutes, quads | quadriceps | calves, core, glutes | Beim niedrigen Aufstieg streckt sich das Standknie. Das Gesäß unterstützt die Hüftstreckung. |
| Knie-Liegestütz mit Ball als Tiefenmarke | pectorals, triceps | chest | core, shoulders, triceps | Der Ball markiert die Tiefe. Die Arme drücken vom Boden, Brust und Trizeps sind erfasst. |
| Schulterbreiter Klimmzug im Obergriff | biceps, lats | lats | biceps, core, forearms-grip, upper-back | Der Obergriffzug kombiniert Schulterbewegung und Ellbogenbeugung. Der Bizeps ist bereits erfasst. |
| Klimmzug mit etwas breiterem Obergriff | abs, lats | lats | biceps, core, forearms-grip, upper-back | **Korrektur.** Auch im etwas breiteren Obergriff beugen sich die Ellbogen. Bizeps und Rumpfstabilisierung ergänzen den Rücken. |
| Untergriffcurl in Rückenlage auf der Flachbank | biceps, forearms | biceps | forearms-grip, upper-arms | Die Oberarme bleiben ruhig. Der Untergriff fordert den Griff zusätzlich zur Ellbogenbeugung. |
| Flache einbeinige Kniebeuge mit zwei Kurzhanteln | glutes, quads | quadriceps | ankles-feet, core, glutes | Das Standbein richtet den Körper auf. Gesäß und Fuß stabilisieren das Gleichgewicht. |
| Kleine Brustkorbdrehung in Bauchlage auf dem Ball | abs, spine | obliques | core, glutes, lower-back | Die kleine Drehung betont die schrägen Bauchmuskeln. Der untere Rücken stabilisiert. |
| Barrendip mit langen Beinen und Pause | pectorals, triceps | triceps | chest, core, shoulders | Der aufrechte Stütz mit geringer Beugung betont die Ellbogenstreckung. Brust sekundär. |
| Rumänisches Kreuzheben mit leichter Übungsstange | glutes, hamstrings | hamstrings | core, forearms-grip, glutes, lower-back | Die Hüftbeuge belastet die Oberschenkelrückseite. Das Gesäß unterstützt beim Aufrichten. |
| Langsames Absenken am Barren mit Aufstehhilfe | pectorals, triceps | triceps | chest, core, shoulders | Der Trizeps bremst die Abwärtsbewegung. Die Beine helfen beim Aufstehen. |
| Geradarmiger Seilzug am hohen Kabel bis zur Hüfte | biceps, lats | lats | core, triceps | Die Ellbogen bleiben nahezu gestreckt. Der Zug zur Hüfte erfolgt über die Schulter, ohne aktiven Curl. |
| Überzug mit leicht gebeugten Armen auf der Negativbank | lats, pectorals | lats | chest, triceps | Beim Überzug bleiben die Ellbogen leicht gebeugt. Der Brustbereich ist sekundär erfasst. |
| Schrägbankdrücken mit Stange im Untergriff | pectorals, triceps | chest | shoulders, triceps | Die Schrägbank verändert die Druckrichtung. Die Ellbogen strecken sich mit Hilfe des Trizeps. |
| Trizepsdrücken mit gerader Stange im Untergriff am Kabel | biceps, triceps | triceps | forearms-grip | Der Untergriff ändert die Richtung der Kraft nicht. Das Abwärtsdrücken streckt die Ellbogen. |
| Schrägbankdrücken mit zwei Kurzhanteln im Neutralgriff | pectorals, triceps | chest | shoulders, triceps | Im Neutralgriff drücken beide Arme vor der Brust. Der Trizeps unterstützt. |
| Schulterdrücken mit Kurzhanteln im Schrägsitz | delts, serratus anterior, upper back | shoulders | triceps, upper-back | Die steile Bank betont die Schulter. Oberer Rücken und Trizeps sind berücksichtigt. Der Katalog führt den Serratus nicht einzeln. |
| Enges Negativbankdrücken an der Multipresse | pectorals, triceps | triceps | chest, shoulders | Der enge Griff betont die Ellbogenstreckung. Der Brustbereich ist mit erfasst. |
| Schulterbreite Kniebeuge an der Multipresse | glutes, quads | quadriceps | core, glutes, hamstrings | Knie und Hüften strecken sich beim Aufrichten. Das Gesäß ist bereits sekundär erfasst. |
