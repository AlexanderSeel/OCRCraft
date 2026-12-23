"use client";

import { useLocale } from "./locale-provider";

export function LocaleSwitcher() {
  const { locale, dictionary, setLocale } = useLocale();
  return <select aria-label={dictionary.language} title={dictionary.language} className="language-control"
    onChange={(event) => setLocale(event.target.value as "de" | "en")} value={locale}>
    <option value="de" aria-label={dictionary.languageGerman}>DE</option>
    <option value="en" aria-label={dictionary.languageEnglish}>EN</option>
  </select>;
}
