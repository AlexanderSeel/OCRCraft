import { SetupForm } from "@/components/setup-form";
import { routeMetadata } from "@/config/route-titles";
import { redirect } from "next/navigation";
import { hasAppUsers } from "@/server/auth/identity-service";

export const dynamic = "force-dynamic";

export default async function SetupPage() {
  if (await hasAppUsers()) redirect("/login");
  return <SetupForm />;
}

export const metadata = routeMetadata("setup");
