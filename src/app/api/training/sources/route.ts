import { getOptionalCurrentActor } from "@/server/auth/identity-service";
import { listTrainingSessions } from "@/server/training/training-session-repository";

export async function GET() {
  if (!await getOptionalCurrentActor()) return new Response(null, { status: 403 });
  const sessions = await listTrainingSessions(false, 60);
  return Response.json(sessions.map(({ id, title, totalDurationMinutes, itemCount }) =>
    ({ id, title, totalDurationMinutes, itemCount })), {
    headers: { "Cache-Control": "private, no-store" },
  });
}
