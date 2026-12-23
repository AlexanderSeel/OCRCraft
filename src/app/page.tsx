import { routeMetadata } from "@/config/route-titles";
import { AppShell } from "@/components/app-shell";
import { DashboardOverview } from "@/components/dashboard/dashboard-overview";
import { getDashboardSnapshot } from "@/server/dashboard/dashboard-repository";

export const dynamic = "force-dynamic";

export default async function HomePage() {
  const snapshot = await getDashboardSnapshot();

  return (
    <AppShell title="Dashboard">
      <DashboardOverview snapshot={snapshot} />
    </AppShell>
  );
}

export const metadata = routeMetadata("overview");
