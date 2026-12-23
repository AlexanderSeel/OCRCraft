import { getOptionalCurrentActor, hasAppUsers } from "@/server/auth/identity-service";
import { LoginForm } from "@/components/login-form";
import { SetupForm } from "@/components/setup-form";
import { routeMetadata } from "@/config/route-titles";
import { AppShell } from "@/components/app-shell";
import { DashboardOverview } from "@/components/dashboard/dashboard-overview";
import { getDashboardSnapshot } from "@/server/dashboard/dashboard-repository";

export const dynamic = "force-dynamic";

export default async function HomePage() {
  // A direct GET / is also Launchbay's readiness check. Query the actual database
  // before showing the public form, without fetching private dashboard data.
  if (!(await getOptionalCurrentActor())) {
    return (await hasAppUsers()) ? <LoginForm /> : <SetupForm />;
  }

  const snapshot = await getDashboardSnapshot();

  return (
    <AppShell title="Dashboard">
      <DashboardOverview snapshot={snapshot} />
    </AppShell>
  );
}

export const metadata = routeMetadata("overview");
