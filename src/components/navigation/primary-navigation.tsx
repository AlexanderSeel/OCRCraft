"use client";

import Link from "@/components/navigation/app-link";
import { useCallback, useEffect, useRef, useState } from "react";
import { usePathname } from "next/navigation";
import { useLocale } from "@/components/i18n/locale-provider";
import { Icon, type IconName } from "@/components/ui/icon";
import { Dialog } from "@/components/ui/dialog";
import { buttonClass } from "@/components/ui/form";

const sections = [
  { de: "Planung", en: "Planning", items: [["overview", "/"], ["training", "/training"], ["groups", "/groups"]] },
  { de: "Bibliothek", en: "Library", items: [["exercises", "/exercises"], ["games", "/games"], ["obstacles", "/obstacles"]] },
  { de: "Inhalte", en: "Content", items: [["media", "/media"], ["aiDrafts", "/exercises/ai-drafts"], ["outdoor", "/admin/outdoor-variants"]] },
] as const;
const navigation = sections.flatMap((section) => [...section.items]);

interface PrimaryNavigationProps {
  readonly variant: "sidebar" | "mobile";
  readonly collapsed?: boolean;
}

function isActivePath(pathname: string, href: string): boolean {
  if (href === "/") return pathname === "/";
  if (href === "/admin" && pathname.startsWith("/admin/outdoor-variants")) return false;
  if (href === "/training" && pathname === "/quick-create") return true;
  if (href === "/exercises" && pathname.startsWith("/exercises/ai-drafts")) return false;
  return pathname === href || pathname.startsWith(`${href}/`);
}

export function PrimaryNavigation({ variant, collapsed = false }: PrimaryNavigationProps) {
  const pathname = usePathname();
  const { dictionary, locale } = useLocale();

  if (variant === "mobile") {
    return <MobileNavigation key={pathname} pathname={pathname} />;
  }

  return (
    <nav aria-label={dictionary.navigationLabel} className="rail-nav flex-1">
      {sections.map((section) => <div key={section.en}>
        {!collapsed && <p className="rail-label">{section[locale]}</p>}
        {section.items.map(([key, href]) => {
          const label = dictionary.navigation[key];
          return <Link key={href} href={href} aria-label={label} title={collapsed ? label : undefined}
            data-tour={`nav-${key}`} className="rail-link" aria-current={isActivePath(pathname, href) ? "page" : undefined}>
            <NavIcon label={key} />{!collapsed && <span>{label}</span>}
          </Link>;
        })}
      </div>)}
    </nav>
  );
}

function MobileNavigation({ pathname }: { readonly pathname: string }) {
  const { dictionary } = useLocale();
  const [open, setOpen] = useState(false);
  const strip = useRef<HTMLDivElement>(null);
  const close = useCallback(() => setOpen(false), []);
  const destinations = [
    ...navigation.map(([key, href]) => ({ key, href, label: dictionary.navigation[key] })),
    { key: "admin", href: "/admin", label: dictionary.administration },
    { key: "help", href: "/help", label: dictionary.helpCenter },
  ];

  useEffect(() => {
    const desktop = window.matchMedia("(min-width: 1024px)");
    const closeOnDesktop = () => { if (desktop.matches) close(); };
    desktop.addEventListener("change", closeOnDesktop);
    return () => desktop.removeEventListener("change", closeOnDesktop);
  }, [close]);

  useEffect(() => {
    const container = strip.current;
    if (!container) return;
    const revealActive = () => {
      const active = container.querySelector<HTMLElement>('[aria-current="page"]');
      if (!active) return;
      const bounds = container.getBoundingClientRect();
      const item = active.getBoundingClientRect();
      if (item.left < bounds.left) container.scrollLeft += item.left - bounds.left;
      else if (item.right > bounds.right) container.scrollLeft += item.right - bounds.right;
    };
    revealActive();
    const observer = new ResizeObserver(revealActive);
    observer.observe(container);
    return () => observer.disconnect();
  }, [pathname, dictionary]);

  return (
    <nav aria-label={dictionary.mobileNavigation} className="mobile-dock lg:hidden">
      <button aria-expanded={open} aria-haspopup="dialog" className={buttonClass("secondary", "m-1.5 shrink-0 text-xs")} onClick={() => setOpen(true)} type="button">{dictionary.allDestinations}</button>
      <div className="min-w-0 flex-1 overflow-x-auto [scrollbar-width:none]" ref={strip}>
        <div className="flex w-max min-w-full gap-0.5 px-1 py-1.5">
          {destinations.map(({ key, href, label }) => (
            <Link aria-current={isActivePath(pathname, href) ? "page" : undefined} className="mobile-destination min-h-11" data-tour={`nav-${key}`} href={href} key={href}>
              <NavIcon label={key} />{label}
            </Link>
          ))}
        </div>
      </div>
      {open ? <Dialog onClose={close} title={dictionary.allDestinations}>
        <div className="grid min-w-0 grid-cols-1 gap-2 sm:grid-cols-2">
          {destinations.map(({ key, href, label }) => {
            const active = isActivePath(pathname, href);
            return <Link aria-current={active ? "page" : undefined} className={buttonClass(active ? "primary" : "secondary", "justify-start")} href={href} key={href} onNavigate={close}><NavIcon label={key} />{label}</Link>;
          })}
        </div>
      </Dialog> : null}
    </nav>
  );
}

const navigationIcons: Record<string, IconName> = {
  admin: "settings", help: "help", overview: "home", training: "plan", exercises: "run", games: "ball",
  aiDrafts: "spark", obstacles: "wall", outdoor: "mountain", groups: "team", media: "large",
};

export function NavIcon({ label }: { readonly label: string }) {
  return <Icon name={navigationIcons[label] ?? "mark"} />;
}
