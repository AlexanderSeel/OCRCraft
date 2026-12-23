# OCR-Frankfurt-Drucklayout

Die Druckansicht unter `/training/[id]/print` verwendet das vom Nutzer gelieferte OCR-Frankfurt-Logo, ein schwarzes Kopfband mit rotem Schrägstreifen und eine eigens erzeugte OCR-Illustration. Die Illustration ist dekorativ, keine Übungsanleitung. [Assetherkunft und vollständiger Generierungsprompt](../public/brand/README.md).

## Eine Einheit als PDF speichern

Unter **Trainings** die Einheit öffnen, die Druckansicht wählen und über **Drucken** im Browser „Als PDF speichern“ auswählen. Die Vorschau funktioniert für alle Altersgruppen. Der Ausdruck hat einen weißen Hintergrund und blendet Navigation und Bedienelemente aus.

- **Kompakter Trainingsplan** zeigt die Zielgruppe bei bekannter Altersgrenze, Dauer, Fokus, Zeitplan, Anweisungen und Material. Ohne Startzeit erscheinen Minuten ab Trainingsbeginn. Die Phasensummen und Zeiten folgen der gespeicherten Reihenfolge. Eine abweichende Gesamtdauer wird markiert. Anschließend folgen Stationskarten mit den verfügbaren Angaben zu Ausführung, Level, Belastung, Sicherheit, Aufsicht und Alternativen.
- **Mit allen Übungsdetails** (`?details=full`) öffnet die ausführlichen Katalogangaben.

## Vereinspläne

Die Arbeitsdatenbank enthält drei Entwürfe für 6–9 Jahre vom 28.09., 09.11. und 30.11.2026 sowie die Einheit ab neun Jahren vom 16.11.2026. Stationen eines gemeinsamen Zeitblocks belegen zusammen dessen Zeit. Am 28.09. beginnen die vier Minuten Dehnen nach der Trinkpause bei Minute 53. Die längere Übungsliste ist eine Auswahl.

Migration 095 ordnet Herkunft und Stationskarten den Einheiten und Zeitblöcken zu. Die Einträge und Bilder selbst gehören zum lokalen Vereinsbestand. Ungeprüfte Abbildungen erscheinen nur im jeweiligen internen Entwurf. Andere Einheiten nutzen freigegebene lokale Medien. Alte Altersgrenzen bleiben erhalten. Die Freigabe der importierten Einheiten prüft die Stationen einschließlich der in einem Block zusammengefassten Übungen.

## Prüfung

`npm run test:e2e -- e2e/training-print.spec.ts` prüft die Vorschau, die Darstellung aus dem Dunkelmodus, Inhalte und Sicherheitsangaben in beiden Ansichten und speichert eine A4-PDF unter `artifacts/print-review/`. Die vier Vereinspläne wurden zusätzlich direkt aus den gespeicherten Entwürfen gedruckt und seitenweise geprüft.
