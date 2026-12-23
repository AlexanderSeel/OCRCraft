import "server-only";
import { cache } from "react";
import { cookies } from "next/headers";
import { screenCopy } from "./screen-copy";

export const getScreenCopy = cache(async () => {
  const locale = (await cookies()).get("ocrcraft-locale")?.value;
  return screenCopy(locale === "en" ? "en" : "de");
});
