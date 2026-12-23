"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { LoginFields } from "@/components/login-fields";
import { useState } from "react";
import { Dialog } from "@/components/ui/dialog";
import { buttonClass } from "@/components/ui/form";

export function IdentityLoginDialog() {
  const ui = useScreenCopy();
  const [open, setOpen] = useState(false);
  return <>
    <button className={buttonClass("secondary", "min-h-10 px-3 text-xs")} onClick={() => setOpen(true)} type="button">{ui.t("Anmelden")}</button>
    {open ? <Dialog eyebrow={ui.t("Identität")} onClose={() => setOpen(false)} title={ui.t("Vereinskonto anmelden")}>
      <LoginFields />
    </Dialog> : null}
  </>;
}
