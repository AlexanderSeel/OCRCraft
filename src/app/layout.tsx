import { getScreenCopy } from "@/i18n/server-copy";
import { ThemeListener } from "@/components/theme/theme-switcher";
import { PlanningTransferProvider } from "@/components/training/planning-transfer-provider";
import type { Metadata } from "next";
import type { ReactNode } from "react";
import { ToastProvider } from "@/components/ui/toast";
import { LocaleProvider } from "@/components/i18n/locale-provider";
import { APP_VERSION } from "@/config/app-version";
import { RouteDocumentTitle } from "@/components/navigation/route-document-title";
import "./globals.css";
import "../components/ui/system.css";
import "../components/ui/workspace.css";
import "../components/ui/editor.css";

export const metadata: Metadata = {
  title: { default: `OCRCraft ${APP_VERSION}`, template: `%s · OCRCraft ${APP_VERSION}` },
  description: "Trainingsplanung für OCR, Functional Training und Breitensport",
};

const themeBootstrapScript = `(() => {
  try {
    const key = "ocrcraft-theme";
    const stored = localStorage.getItem(key);
    const preference = stored === "light" || stored === "dark" || stored === "system" ? stored : "system";
    const resolved = preference === "system"
      ? (matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light")
      : preference;
    const root = document.documentElement;
    root.dataset.themePreference = preference;
    root.dataset.theme = resolved;
    root.style.colorScheme = resolved;
  } catch {
    document.documentElement.dataset.themePreference = "system";
  }
})();`;

interface RootLayoutProps {
  readonly children: ReactNode;
}

export default async function RootLayout({ children }: RootLayoutProps) {
  const { locale } = await getScreenCopy();
  return (
    <html lang={locale} suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeBootstrapScript }} />
      </head>
      <body><ThemeListener /><LocaleProvider initialLocale={locale}><ToastProvider><RouteDocumentTitle /><PlanningTransferProvider>{children}</PlanningTransferProvider></ToastProvider></LocaleProvider></body>
    </html>
  );
}
