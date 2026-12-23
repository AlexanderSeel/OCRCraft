"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { z } from "zod";
import type { SetupFailure } from "@/server/auth/setup-validation";
import { createBrowserSession, SESSION_SECONDS } from "@/server/auth/identity-assertion";
import { authenticateAppUser, createAppUser, createFirstSuperAdmin, deleteAppUser, findAppUser, getClubAccessCode, saveClubAccessCode, setAppUserPassword, trainerQualificationSchema, updateAppUser, userRoleSchema } from "@/server/auth/identity-service";

const emailSchema = z.string().trim().toLowerCase().email();

async function startSession(email: string) {
  (await cookies()).set("ocrcraft-actor", createBrowserSession(email), {
    httpOnly: true, sameSite: "lax", secure: process.env.NODE_ENV === "production", maxAge: SESSION_SECONDS, path: "/",
  });
}

type LoginError = "credentials" | "unavailable";
export async function loginAction(_previous: LoginError | null, formData: FormData): Promise<LoginError> {
  const identity = String(formData.get("identity") ?? "").trim();
  const password = formData.get("password");
  const code = formData.get("code");
  if (!identity || identity.length > 254 || (password !== null && code !== null)) return "credentials";
  try {
    const user = typeof password === "string"
      ? await authenticateAppUser(identity, password)
      : typeof code === "string" && code.trim() && code.trim() === await getClubAccessCode()
        ? await findAppUser(identity)
        : null;
    if (!user) return "credentials";
    await startSession(user.email);
  } catch {
    return "unavailable";
  }
  redirect("/");
}

export async function logoutAction(): Promise<void> {
  (await cookies()).delete("ocrcraft-actor");
  redirect("/login?loggedOut=1");
}

export async function setupFirstSuperAdminAction(_previous: SetupFailure | null, formData: FormData): Promise<SetupFailure> {
  try {
    const result = await createFirstSuperAdmin({
      setupCode: String(formData.get("setupCode") ?? ""),
      email: String(formData.get("email") ?? ""),
      username: String(formData.get("username") ?? ""),
      firstName: String(formData.get("firstName") ?? ""),
      lastName: String(formData.get("lastName") ?? ""),
      password: String(formData.get("password") ?? ""),
      clubAccessCode: String(formData.get("clubAccessCode") ?? ""),
    });
    if (!("user" in result)) return result;
    await startSession(result.user.email);
  } catch {
    return { error: "save" };
  }
  redirect("/");
}

export async function saveClubAccessCodeAction(formData: FormData): Promise<void> {
  try {
    await saveClubAccessCode(String(formData.get("clubAccessCode") ?? ""));
  } catch {
    redirect("/admin?tab=users&userError=access-code");
  }
  redirect("/admin?tab=users&userSaved=access-code");
}

export async function createUserAction(formData: FormData): Promise<void> {
  try {
    await createAppUser({
      email: String(formData.get("email") ?? ""),
      username: String(formData.get("username") ?? ""),
      firstName: String(formData.get("firstName") ?? ""),
      lastName: String(formData.get("lastName") ?? ""),
      role: userRoleSchema.parse(formData.get("role")),
      trainerQualificationLevel: trainerQualificationSchema.parse(formData.get("trainerQualificationLevel") ?? "none"),
      password: String(formData.get("password") ?? ""),
    });
  } catch {
    redirect("/admin?tab=users&userError=1");
  }
  redirect("/admin?tab=users&userSaved=1");
}

export async function updateUserAction(formData: FormData): Promise<void> {
  const userId = String(formData.get("id") ?? "");
  try {
    const image = formData.get("profileImage");
    let profileImageData: string | undefined;
    let profileImageContentType: string | undefined;
    if (image instanceof File && image.size > 0) {
      if (image.size > 2 * 1024 * 1024 || !["image/jpeg", "image/png", "image/webp"].includes(image.type)) throw new Error("invalid-profile-image");
      profileImageData = Buffer.from(await image.arrayBuffer()).toString("base64");
      profileImageContentType = image.type;
    }
    await updateAppUser({
      id: String(formData.get("id") ?? ""),
      email: String(formData.get("email") ?? ""),
      role: userRoleSchema.parse(formData.get("role")),
      active: formData.get("active") === "on",
      username: String(formData.get("username") ?? ""),
      firstName: String(formData.get("firstName") ?? ""),
      lastName: String(formData.get("lastName") ?? ""),
      education: String(formData.get("education") ?? ""),
      trainerQualificationLevel: trainerQualificationSchema.parse(formData.get("trainerQualificationLevel") ?? "none"),
      bio: String(formData.get("bio") ?? ""),
      specialties: String(formData.get("specialties") ?? ""),
      profileImageUri: String(formData.get("profileImageUri") ?? ""),
      profileImageData,
      profileImageContentType,
    });
  } catch (error) {
    const code = isAuthorizationError(error) ? "permission" : "invalid";
    const field = code === "invalid" ? validationField(error, formData) : undefined;
    const fieldQuery = field ? `&field=${encodeURIComponent(field)}` : "";
    redirect(`/admin/users/${encodeURIComponent(userId)}/edit?error=${code}${fieldQuery}`);
  }
  redirect(`/admin/users/${encodeURIComponent(userId)}/edit?saved=1`);
}

type UserEditField =
  | "id"
  | "email"
  | "role"
  | "username"
  | "firstName"
  | "lastName"
  | "education"
  | "trainerQualificationLevel"
  | "bio"
  | "specialties"
  | "profileImage"
  | "profileImageUri";

function isAuthorizationError(error: unknown): boolean {
  if (!(error instanceof Error)) return false;
  return error.message.includes("authorized") || error.message.includes("authenticated");
}

function validationField(error: unknown, formData: FormData): UserEditField | undefined {
  if (error instanceof z.ZodError) {
    const field = error.issues[0]?.path[0];
    if (typeof field === "string" && [
      "id", "email", "role", "username", "firstName", "lastName", "education",
      "trainerQualificationLevel", "bio", "specialties", "profileImageUri",
    ].includes(field)) return field as UserEditField;

    // Individual schemas are parsed by updateAppUser, so Zod reports an empty
    // path here. Re-run the same boundary checks against the submitted values
    // to retain the field association for the UI.
    const checks: readonly [UserEditField, () => boolean][] = [
      ["email", () => emailSchema.safeParse(formData.get("email")).success],
      ["firstName", () => z.string().trim().min(1).max(80).safeParse(formData.get("firstName")).success],
      ["lastName", () => z.string().trim().min(1).max(80).safeParse(formData.get("lastName")).success],
      ["username", () => z.string().trim().regex(/^[a-zA-Z0-9._-]{3,40}$/).safeParse(formData.get("username")).success],
      ["role", () => userRoleSchema.safeParse(formData.get("role")).success],
      ["education", () => z.string().trim().max(240).safeParse(formData.get("education")).success],
      ["trainerQualificationLevel", () => trainerQualificationSchema.safeParse(formData.get("trainerQualificationLevel")).success],
      ["bio", () => z.string().trim().max(1000).safeParse(formData.get("bio")).success],
      ["specialties", () => z.string().trim().max(500).safeParse(formData.get("specialties")).success],
      ["profileImageUri", () => z.string().trim().max(500).refine((value) => !value || /^(https?:\/\/|\/)/.test(value)).safeParse(formData.get("profileImageUri")).success],
    ];
    return checks.find(([, valid]) => !valid)?.[0];
  }
  if (error instanceof Error && error.message === "invalid-profile-image") return "profileImage";
  if (error instanceof Error && error.message.includes("Username is already in use")) return "username";
  if (error instanceof Error && error.message.includes("Email is already in use")) return "email";
  if (error instanceof Error && error.message.includes("profile image URI")) return "profileImageUri";
  return undefined;
}

export async function setUserPasswordAction(formData: FormData): Promise<void> {
  const userId = String(formData.get("id") ?? "");
  try {
    await setAppUserPassword(String(formData.get("id") ?? ""), String(formData.get("password") ?? ""));
  } catch (error) {
    const code = isAuthorizationError(error) ? "permission" : "invalid";
    redirect(`/admin/users/${encodeURIComponent(userId)}/edit?error=${code}`);
  }
  redirect(`/admin/users/${encodeURIComponent(userId)}/edit?saved=password`);
}

export async function deleteUserAction(formData: FormData): Promise<void> {
  try {
    await deleteAppUser(String(formData.get("id") ?? ""));
  } catch (error) {
    const code = isAuthorizationError(error) ? "permission" : "delete";
    redirect(`/admin?tab=users&userError=${code}`);
  }
  redirect("/admin?tab=users&userSaved=deleted");
}
