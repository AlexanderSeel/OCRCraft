"use client";

import { useRouter } from "next/navigation";
import { screenCopy } from "@/i18n/screen-copy";
import { createContext, useContext, useEffect, useMemo, useSyncExternalStore, type ReactNode } from "react";
import { getDictionary, isLocale, type Locale, type UiDictionary } from "@/i18n/dictionaries";

const STORAGE_KEY = "ocrcraft-locale";
interface LocaleContextValue { readonly locale: Locale; readonly dictionary: UiDictionary; readonly setLocale: (locale: Locale) => void; }
const LocaleContext = createContext<LocaleContextValue | null>(null);

export function LocaleProvider({ children, initialLocale = "de" }: { readonly children: ReactNode; readonly initialLocale?: Locale }) {
  const router = useRouter();
  const locale = useSyncExternalStore(subscribeToLocale, () => readLocale() ?? initialLocale, () => initialLocale);
  useEffect(() => {
    document.documentElement.lang = locale;
    document.documentElement.dataset.locale = locale;
    // Migrate existing browser preferences and keep server-rendered copy in sync.
    if (locale !== initialLocale && readLocale() === locale) {
      document.cookie = STORAGE_KEY + "=" + locale + "; Path=/; Max-Age=31536000; SameSite=Lax";
      if (document.cookie.split("; ").includes(STORAGE_KEY + "=" + locale)) router.refresh();
    }
  }, [locale, initialLocale, router]);
  function setLocale(next: Locale) { window.localStorage.setItem(STORAGE_KEY, next); window.dispatchEvent(new Event("ocrcraft-locale-change")); }
  const value = useMemo(() => ({ locale, dictionary: getDictionary(locale), setLocale }), [locale]);
  return <LocaleContext.Provider value={value}>{children}</LocaleContext.Provider>;
}

function readLocale(): Locale | undefined {
  if (typeof window === "undefined") return "de";
  const stored = window.localStorage.getItem(STORAGE_KEY);
  return isLocale(stored) ? stored : undefined;
}

function subscribeToLocale(onChange: () => void): () => void {
  window.addEventListener("storage", onChange);
  window.addEventListener("ocrcraft-locale-change", onChange);
  return () => { window.removeEventListener("storage", onChange); window.removeEventListener("ocrcraft-locale-change", onChange); };
}

export function useLocale(): LocaleContextValue {
  const value = useContext(LocaleContext);
  if (!value) throw new Error("useLocale must be used inside LocaleProvider.");
  return value;
}

export function useScreenCopy() {
  return screenCopy(useLocale().locale);
}
