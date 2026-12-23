import { SessionSheetView } from "@/components/training/session-sheet";
import { readSessionSheet } from "@/server/training/session-sheet-repository";
import { getLatestTrainingGeneration } from "@/server/training/training-generation-repository";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { buttonClass } from "@/components/ui/form";
import { notFound } from "next/navigation";
import { TrainingPresentationControls } from "@/components/training/training-presentation-controls";
import { TrainingReadonlySession } from "@/components/training/training-readonly-session";
import { getTrainingExerciseGuidanceMap } from "@/server/training/training-exercise-guidance-repository";
import { getTrainingSessionById } from "@/server/training/training-session-repository";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly params: Promise<{ id: string }>;
  readonly searchParams: Promise<{ details?: string | string[] }>;
}

export default async function TrainingPrintPage({ params, searchParams }: PageProps) {
  const { id } = await params;
  const fullDetails = (await searchParams).details === "full";
  const session = await getTrainingSessionById(id);
  if (!session) notFound();

  const exerciseIds = session.phases.flatMap((phase) =>
    phase.items.flatMap((item) => item.exerciseId ? [item.exerciseId] : []),
  );
  const [guidanceByExerciseId, sheet, generation] = await Promise.all([
    getTrainingExerciseGuidanceMap(exerciseIds, session.locale), readSessionSheet(session), getLatestTrainingGeneration(session.id),
  ]);

  return (
    <main className="min-h-screen bg-[var(--surface)] p-4 text-[var(--foreground)] sm:p-8 print:min-h-0 print:p-0" id="training-print-view">
      <style>{`
        #training-print-view {
          --foreground: #111111;
          --muted: #333333;
          --border: #bbbbbb;
          --surface: #ffffff;
          --surface-subtle: #ffffff;
          --surface-elevated: #ffffff;
          --warning-border: #d71939;
          --warning-bg: #ffffff;
        }
        @media print {
          @page { size: A4; margin: 10mm 11mm 14mm;
            @bottom-left { content: "OCR FRA   /   OCRCraft"; font: bold 8pt Arial; color: #b6122c; }
            @bottom-right { content: counter(page) " / " counter(pages); font: bold 8pt Arial; }
          }
          html, body { background: #fff !important; color-scheme: light; }
        }
      `}</style>

      <div className="mx-auto max-w-[210mm]">
        <div className="mb-5 flex flex-wrap items-center justify-between gap-3 print:hidden">
          <Link
            className={buttonClass("secondary")}
            href={`/training/${session.id}`}
          >
            ← {session.locale === "en" ? "Training session" : "Training"}
          </Link>
          <Link className={buttonClass("secondary")} href={`/training/${session.id}/print${fullDetails ? "" : "?details=full"}`}>
            {session.locale === "en" ? (fullDetails ? "Compact session plan" : "Include all exercise details") : (fullDetails ? "Kompakter Trainingsplan" : "Mit allen Übungsdetails")}
          </Link>
          <TrainingPresentationControls showPrint />
          <span className="text-xs">{session.locale === "en" ? "Choose Save as PDF in the print dialog." : "Für den Export im Druckdialog „Als PDF speichern“ wählen."}</span>
        </div>

        {!fullDetails ? <SessionSheetView session={session} sheet={sheet} guidance={guidanceByExerciseId} target={generation?.request} /> : <TrainingReadonlySession
          guidanceByExerciseId={guidanceByExerciseId}
          presentation="print"
          sheet={sheet}
          session={session}
        />}
      </div>
    </main>
  );
}

export const metadata = routeMetadata("trainingPrint");
