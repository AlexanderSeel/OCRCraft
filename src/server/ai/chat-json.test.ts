import { expect, it } from "vitest";
import { chatFailure, chatJsonBody } from "./chat-json";

it("requests structured chat output without forcing model sampling options", () => {
  const request = JSON.parse(chatJsonBody("model", "json", { exercise: "test" }));
  expect(request).toEqual({ model: "model", response_format: { type: "json_object" },
    messages: [{ role: "system", content: "json" }, { role: "user", content: '{"exercise":"test"}' }] });
});

it("keeps the rejected parameter and status without exposing the upstream message", async () => {
  const response = Response.json({ error: { code: "unsupported_value", param: "temperature", message: "private input" } }, { status: 400 });
  expect((await chatFailure(response)).message).toBe("AI provider failed (400 · unsupported_value · temperature)");
  expect((await chatFailure(new Response("private input", { status: 502 }))).message).toBe("AI provider failed (502)");
});
