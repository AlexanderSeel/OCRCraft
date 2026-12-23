import { FieldCheck } from "@/components/training/field-check";
import { readFieldPlan } from "@/server/training/field-check-repository";
import { readSessionSheet } from "@/server/training/session-sheet-repository";
import { routeMetadata } from "@/config/route-titles";
import { notFound } from "next/navigation";
import { TrainingPresentationToolbar } from "@/components/training/training-presentation-toolbar";
import { TrainingReadonlySession } from "@/components/training/training-readonly-session";
import { getTrainingExerciseGuidanceMap } from "@/server/training/training-exercise-guidance-repository";
import { getTrainingSessionById } from "@/server/training/training-session-repository";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly params: Promise<{ id: string }>;
}

export default async function TrainingTrainerPage({ params }: PageProps) {
  const { id } = await params;
  const session = await getTrainingSessionById(id);
  if (!session) notFound();

  const exerciseIds = session.phases.flatMap((phase) =>
    phase.items.flatMap((item) => item.exerciseId ? [item.exerciseId] : []),
  );
  const [guidanceByExerciseId, sheet, plan] = await Promise.all([
    getTrainingExerciseGuidanceMap(exerciseIds, session.locale),
    session.source === "imported" ? readSessionSheet(session) : undefined,
    readFieldPlan(session),
  ]);

  return (
    <main
      className="min-h-screen overflow-auto bg-[var(--background)] p-4 text-[var(--foreground)] sm:p-6 lg:p-8 fullscreen:p-4"
      id="training-trainer-view"
    >
      <div className="mx-auto max-w-6xl">
        <TrainingPresentationToolbar sessionId={session.id} />

        <TrainingReadonlySession
          guidanceByExerciseId={guidanceByExerciseId}
          fieldCheck={<FieldCheck key={session.id + session.updatedAt} plan={plan} />}
          presentation="trainer"
          sheet={sheet}
          session={session}
        />
      </div>
    </main>
  );
}

export const metadata = routeMetadata("trainingPresent");
