import { beforeEach, expect, it, vi } from "vitest";
import { approveSelectedAiExerciseDraftsAction, rejectAiExerciseDraftAction } from "./actions";

const repo = vi.hoisted(() => ({ approveAiExerciseDraft: vi.fn(), rejectAiExerciseDraft: vi.fn() }));
vi.mock("@/server/exercises/ai-exercise-draft-repository", () => repo);
vi.mock("@/server/exercises/ai-exercise-draft-service", () => ({}));
vi.mock("@/server/auth/identity-service", () => ({ requireTrainer: vi.fn() }));
vi.mock("next/cache", () => ({ revalidatePath: vi.fn() }));
vi.mock("next/navigation", () => ({ redirect: (url: string) => { throw new Error(url); } }));

const [first, second, hidden] = Array.from({ length: 3 }, () => crypto.randomUUID());
function selection(...ids: string[]) {
  const data = new FormData();
  for (const id of ids) data.append("draftId", id);
  return approveSelectedAiExerciseDraftsAction([first, second], data);
}

beforeEach(() => { vi.clearAllMocks(); });

it("approves only selected drafts from the reviewed page once", async () => {
  repo.approveAiExerciseDraft.mockResolvedValue("created");
  await expect(selection(second, second)).rejects.toThrow("batchApproved=1&batchSkipped=0");
  expect(repo.approveAiExerciseDraft.mock.calls).toEqual([[second]]);
});

it("rejects empty or out-of-page selections before processing any draft", async () => {
  await expect(selection()).rejects.toThrow("error=selection");
  await expect(selection(first, hidden)).rejects.toThrow("error=selection");
  expect(repo.approveAiExerciseDraft).not.toHaveBeenCalled();
});

it("reports changed drafts without treating navigation as a database error", async () => {
  repo.approveAiExerciseDraft.mockResolvedValueOnce(null).mockRejectedValueOnce(new Error("blocked"));
  await expect(selection(first, second)).rejects.toThrow("batchApproved=0&batchSkipped=2");
  const data = new FormData();
  data.set("id", first);
  repo.rejectAiExerciseDraft.mockResolvedValue(false);
  await expect(rejectAiExerciseDraftAction(data)).rejects.toThrow("error=not-pending");
});
