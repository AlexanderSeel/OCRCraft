import { LoginForm } from "@/components/login-form";
import { routeMetadata } from "@/config/route-titles";
import { redirect } from "next/navigation";
import { hasAppUsers } from "@/server/auth/identity-service";

export const dynamic = "force-dynamic";

export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; loggedOut?: string }>;
}) {
  if (!(await hasAppUsers())) redirect("/setup");
  return <LoginForm {...await searchParams} />;
}

export const metadata = routeMetadata("login");
