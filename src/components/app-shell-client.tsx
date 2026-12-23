"use client";

import { useCallback, useState, type ReactNode } from "react";
import { usePathname } from "next/navigation";
import { WorkspaceHeading, workspaceFor } from "./ui/workspace";
import { Dialog } from "./ui/dialog";
import { ThemeSwitcher } from "./theme/theme-switcher";
import { logoutAction } from "@/app/admin/identity-actions";
import { buttonClass } from "./ui/form";
import { Brand } from "./ui/brand";
import { PrimaryNavigation } from "@/components/navigation/primary-navigation";
import { CollapsibleSidebar } from "@/components/layout/collapsible-sidebar";
import { QueueStatusIndicator } from "@/components/queue-status-indicator";
import { FormValidation } from "@/components/forms/form-validation";
import { LocaleSwitcher } from "@/components/i18n/locale-switcher";
import { useLocale } from "@/components/i18n/locale-provider";
import { Breadcrumbs } from "@/components/navigation/breadcrumbs";
import { GuidedTour } from "@/components/onboarding/guided-tour";
import type { BreadcrumbSection } from "@/components/navigation/breadcrumbs";

interface AppShellClientProps {
  readonly title: string;
  readonly subtitle?: string;
  readonly actions?: ReactNode;
  readonly children: ReactNode;
  readonly currentUser: { readonly id: string; readonly displayName: string; readonly role: string };
  readonly breadcrumbSection?: BreadcrumbSection;
}

export function AppShellClient({ title, subtitle, actions, children, currentUser, breadcrumbSection }: AppShellClientProps) {
  const { dictionary, locale } = useLocale();
  const pathname = usePathname();
  const [profile, showProfile] = useState(false);
  const close = useCallback(() => showProfile(false), []);
  const roleLabel = currentUser.role === "super_admin" ? "Super-Admin" : currentUser.role === "admin" ? "Admin" : "Trainer";
  const initials = currentUser.displayName.split(/\s+/).filter(Boolean).slice(0, 2).map((part) => part[0]).join("").toUpperCase();

  return <div className="app-shell min-h-screen lg:flex lg:h-dvh lg:min-h-0 lg:overflow-hidden">
    <a className="sr-only focus:not-sr-only focus:fixed focus:left-3 focus:top-3 focus:z-[2147482000] focus:rounded-md focus:bg-[var(--control-strong)] focus:px-3 focus:py-2.5 focus:text-sm focus:font-black focus:text-[var(--control-strong-foreground)]" href="#main-content">{dictionary.skipToContent}</a>
    <CollapsibleSidebar />
    <div className="min-w-0 flex-1 lg:h-dvh lg:min-h-0 lg:overflow-y-auto lg:overscroll-contain">
      <header className="app-header sticky top-0 z-20 border-b border-[var(--border)]">
        <div className="app-width flex min-h-15 items-center justify-between gap-2">
          <div className="hidden min-w-0 lg:block"><Breadcrumbs current={title} section={breadcrumbSection} /></div>
          <div className="lg:hidden"><Brand compact /></div>
          <div className="flex shrink-0 items-center gap-1">
            <QueueStatusIndicator actorId={currentUser.id} key={currentUser.id} />
            <GuidedTour />
            <LocaleSwitcher />
            <button type="button" className={buttonClass("ghost", "profile-button")} aria-haspopup="dialog" title={currentUser.displayName}
              aria-label={currentUser.displayName + " · " + roleLabel} onClick={() => showProfile(true)}>{initials}</button>
          </div>
        </div>
        {profile && <Dialog title={currentUser.displayName} eyebrow={roleLabel} onClose={close}>
          <div className="flex flex-wrap justify-between gap-3">
            <ThemeSwitcher />
            <form action={logoutAction}><button type="submit" className={buttonClass("secondary")}>{locale === "de" ? "Abmelden" : "Sign out"}</button></form>
          </div>
        </Dialog>}
      </header>
      <PrimaryNavigation variant="mobile" />
      <main className="app-main app-width" data-tour="page-content" id="main-content" tabIndex={-1}>
        <WorkspaceHeading {...workspaceFor(pathname, locale)} title={title} subtitle={subtitle} actions={actions} actionLabel={dictionary.pageActions} />
        <FormValidation />
        {children}
      </main>
    </div>
  </div>;
}
