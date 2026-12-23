"use client";

import Link from "@/components/navigation/app-link";
import { useSyncExternalStore } from "react";
import { usePathname } from "next/navigation";
import { useLocale } from "@/components/i18n/locale-provider";
import { NavIcon, PrimaryNavigation } from "@/components/navigation/primary-navigation";
import { APP_RELEASE_LABEL } from "@/config/app-version";
import { buttonClass } from "@/components/ui/form";
import { Brand } from "@/components/ui/brand";
import { Icon } from "@/components/ui/icon";

const key = "ocrcraft-sidebar-collapsed";
const change = "ocrcraft-sidebar";
function subscribe(notify: () => void) {
  window.addEventListener(change, notify);
  window.addEventListener("storage", notify);
  return () => {
    window.removeEventListener(change, notify);
    window.removeEventListener("storage", notify);
  };
}
let fallback = false;
function snapshot() {
  try { return localStorage.getItem(key) === "1"; } catch { return fallback; }
}

export function CollapsibleSidebar() {
  const { dictionary, locale } = useLocale();
  const pathname = usePathname();
  const collapsed = useSyncExternalStore(subscribe, snapshot, () => false);
  const de = locale === "de";
  const toggleLabel = collapsed ? (de ? "Hauptnavigation vergrößern" : "Expand navigation")
    : (de ? "Hauptnavigation verkleinern" : "Collapse navigation");
  function toggle() {
    fallback = !collapsed;
    try { localStorage.setItem(key, collapsed ? "0" : "1"); } catch { /* Session only */ }
    window.dispatchEvent(new Event(change));
  }
  return <aside className="app-rail hidden lg:flex" data-compact={collapsed}>
    <div className="rail-top">
      <Link href="/"><Brand compact={collapsed} /></Link>
      <button type="button" className={buttonClass("ghost", "rail-toggle p-0")} aria-label={toggleLabel} title={toggleLabel} onClick={toggle}>
        <Icon name="next" size={17} />
      </button>
    </div>
    <PrimaryNavigation collapsed={collapsed} variant="sidebar" />
    <div className="rail-footer">
      {([["admin", "/admin?tab=overview", dictionary.administration], ["help", "/help", dictionary.helpCenter]] as const).map(([id, href, label]) =>
        <Link key={id} href={href} className="rail-link" data-tour={"nav-" + id} title={label} aria-label={label}
          aria-current={pathname.startsWith("/" + id) && pathname !== "/admin/outdoor-variants" ? "page" : undefined}>
          <NavIcon label={id} />{!collapsed && label}
        </Link>)}
      {!collapsed && <div className="rail-label">{APP_RELEASE_LABEL}</div>}
    </div>
  </aside>;
}
