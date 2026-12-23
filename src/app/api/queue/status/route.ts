import { NextResponse } from "next/server";
import { getAppTaskSummary, listQueueIssues } from "@/server/queue/app-task-repository";

const headers = { "cache-control": "no-store" };

export async function GET(request: Request) {
  const countsOnly = new URL(request.url).searchParams.get("summary") === "1";
  try {
    const [summary, issues] = await Promise.all([
      getAppTaskSummary(),
      countsOnly ? undefined : listQueueIssues(12),
    ]);
    return NextResponse.json({ ...summary, issues }, { headers });
  } catch {
    return NextResponse.json({ queued: 0, running: 0, failed: 0, issues: [], stale: true }, { headers });
  }
}
