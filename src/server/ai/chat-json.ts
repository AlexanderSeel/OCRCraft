// Some models only accept their default temperature. Keep the payload portable.
export function chatJsonBody(model: string, system: string, payload: unknown) {
  return JSON.stringify({
    model, response_format: { type: "json_object" },
    messages: [
      { role: "system", content: system },
      { role: "user", content: JSON.stringify(payload) },
    ],
  });
}

// Never echo upstream message text, which can include submitted data or credentials.
export async function chatFailure(response: Response) {
  const result = await response.json().catch(() => null);
  const fields = [result?.error?.code, result?.error?.param].filter((value) =>
    typeof value === "string" && /^[a-z][a-z0-9_.-]{0,63}$/i.test(value));
  return new Error("AI provider failed (" + [response.status, ...fields].join(" · ") + ")");
}
