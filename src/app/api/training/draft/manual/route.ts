import { getOptionalCurrentActor } from "@/server/auth/identity-service";
import { manualCommand, planManually } from "@/server/training/manual-planning-service";

export async function POST(request: Request) {
  if (!await getOptionalCurrentActor()) return new Response(null, { status: 403 });
  const parsed = manualCommand.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return Response.json({ error: "invalid-plan" }, { status: 400 });
  try {
    return Response.json(await planManually(parsed.data));
  } catch (error) {
    return Response.json({ error: "review-failed", message: error instanceof Error ? error.message : undefined }, { status: 422 });
  }
}
