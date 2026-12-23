"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { EditorActions } from "@/components/ui/editor";
import { useState } from "react";
import { Dialog } from "@/components/ui/dialog";
import { buttonClass, formControlClass } from "@/components/ui/form";

export function IdentityLoginDialog({ action }: { readonly action: (formData: FormData) => Promise<void> }) {
  const ui = useScreenCopy();
  const [open, setOpen] = useState(false);
  return <>
    <button className={buttonClass("secondary", "min-h-10 px-3 text-xs")} onClick={() => setOpen(true)} type="button">{ui.t("Anmelden")}</button>
    {open ? <Dialog eyebrow={ui.t("Identität")} onClose={() => setOpen(false)} title={ui.t("Vereinskonto anmelden")}>
      <form action={action} className="editor-stack">
        <p className="text-sm leading-6 text-[var(--muted)]">{ui.t("Melde dich mit E-Mail oder Username und Passwort an. Der Vereinszugangscode ist nur als lokaler Bootstrap-Fallback vorgesehen.")}</p>
        <label className="ui-field">{ui.t("E-Mail oder Username")}<input className={formControlClass} autoComplete="username" name="identity" required /></label>
        <label className="ui-field">{ui.t("Passwort")}<input className={formControlClass} minLength={8} autoComplete="current-password" name="password" type="password" /></label>
        <label className="ui-field">{ui.t("Optionaler Vereinszugangscode")}<input className={formControlClass} name="code" type="password" /></label>
        <EditorActions><button className={buttonClass("primary")} type="submit">{ui.t("Anmelden")}</button></EditorActions>
      </form>
    </Dialog> : null}
  </>;
}
