export async function postManual<T>(body: string, fallback: string, signal?: AbortSignal): Promise<T> {
  const response = await fetch("/api/training/draft/manual", { method: "POST", headers: { "content-type": "application/json" }, body, signal });
  const result = await response.json().catch(() => null);
  if (!response.ok || !result) throw new Error(result?.message ?? fallback);
  return result;
}
