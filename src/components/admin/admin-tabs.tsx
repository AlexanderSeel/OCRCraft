import { getScreenCopy } from "@/i18n/server-copy";
import { Icon, type IconName } from "@/components/ui/icon";
import Link from "@/components/navigation/app-link";

export const ADMIN_TABS = [
  ["overview", "Übersicht"],
  ["database", "Datenbank"],
  ["quality", "Datenqualität"],
  ["queue", "Aufgabenqueue"],
  ["users", "Benutzer & Profile"],
  ["roles", "Rollen & Rechte"],
  ["settings", "Einstellungen"],
  ["imports", "Importe"],
  ["outdoor", "Outdoor-Varianten"],
] as const;

export type AdminTab = (typeof ADMIN_TABS)[number][0];

export function normalizeAdminTab(value?: string): AdminTab {
  return ADMIN_TABS.some(([id]) => id === value) ? (value as AdminTab) : "overview";
}

const tabIcons = {
  overview: "small", database: "list", quality: "check", queue: "clock",
  users: "team", roles: "shield", settings: "settings", imports: "upload", outdoor: "mountain",
} satisfies Record<AdminTab, IconName>;

export async function AdminTabs({ active }: { readonly active: AdminTab }) {
  const ui = await getScreenCopy();
  return (
    <nav aria-label={ui.t("Administrationsbereiche")} className="workspace-nav ui-card">
      {ADMIN_TABS.map(([id, label]) => (
        <Link
          aria-current={active === id ? "page" : undefined}
          href={id === "outdoor" ? "/admin/outdoor-variants" : `/admin?tab=${id}`}
          key={id}
        >
          <Icon name={tabIcons[id]} size={18} />{ui.label(label)}
        </Link>
      ))}
    </nav>
  );
}
