import type { ReactNode } from "react";
import { LocaleSwitcher } from "./i18n/locale-switcher";
import { Brand } from "./ui/brand";
import { Alert } from "./ui/feedback";

export function AuthPanel({ title, description, error, notice, wide, children }: {
  title: string;
  description: string;
  error?: string;
  notice?: string;
  wide?: boolean;
  children: ReactNode;
}) {
  return (
    <main className="auth-page grid min-h-screen place-items-center p-4">
      <section className={`ui-card w-full min-w-0 p-5 sm:p-6 ${wide ? "max-w-2xl" : "max-w-md"}`}>
        <div className="flex items-center justify-between gap-2"><Brand /><LocaleSwitcher /></div>
        <h1 className="mt-7 text-2xl font-black">{title}</h1>
        <p className="mt-2 text-sm leading-6 text-[var(--muted)]">{description}</p>
        {error && <Alert className="mt-4" tone="danger">{error}</Alert>}
        {notice && <Alert className="mt-4" tone="success">{notice}</Alert>}
        {children}
      </section>
    </main>
  );
}
