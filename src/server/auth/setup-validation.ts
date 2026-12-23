import { z } from "zod";
import { checkSetupCode } from "./setup-code";

const schema = z.object({
  setupCode: z.string(),
  firstName: z.string().trim().min(1).max(80),
  lastName: z.string().trim().min(1).max(80),
  username: z.string().trim().regex(/^[A-Za-z0-9._-]{3,40}$/),
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(8).max(200),
  clubAccessCode: z.string().trim().min(4).max(200),
});

export type SetupInput = z.input<typeof schema>;
export type SetupField = keyof SetupInput;
export type SetupFailure = { fields: SetupField[] } | { error: "save" | "complete" };

export function validateSetup(input: SetupInput) {
  const result = schema.safeParse(input);
  const fields: SetupField[] = [];
  if (!checkSetupCode(input.setupCode)) fields.push("setupCode");
  if (!result.success) {
    for (const field of Object.keys(result.error.flatten().fieldErrors) as SetupField[]) {
      if (!fields.includes(field)) fields.push(field);
    }
  }
  if (!result.success || fields.length) return { ok: false as const, failure: { fields } };
  return { ok: true as const, data: result.data };
}
