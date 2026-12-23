"use client";

import { useState, type ReactNode } from "react";
import { useFormStatus } from "react-dom";
import { useLocale } from "@/components/i18n/locale-provider";
import { buttonClass } from "./form";
import { Dialog } from "./dialog";
import { EditorActions } from "./editor";

type Confirmation = {
  action: (formData: FormData) => void | Promise<void>;
  children?: ReactNode;
  confirmLabel?: string;
  description: string;
  triggerClassName?: string;
  triggerLabel: string;
  title: string;
};

export function ConfirmPopoverForm({ action, children, confirmLabel, description, triggerClassName, triggerLabel, title }: Confirmation) {
  const [open, setOpen] = useState(false);
  const close = () => setOpen(false);
  return <>
    <button aria-expanded={open} aria-haspopup="dialog" className={triggerClassName ?? buttonClass("danger")}
      onClick={() => setOpen(true)} type="button">{triggerLabel}</button>
    {open && <Dialog title={title} size="confirm" onClose={close}>
      <form className="editor-stack" action={async data => { await action(data); close(); }}
        onSubmit={event => event.stopPropagation()}>
        <p className="text-sm leading-6">{description}</p>
        {children}
        <ConfirmActions close={close} label={confirmLabel}/>
      </form>
    </Dialog>}
  </>;
}

function ConfirmActions({ close, label }: { close: () => void; label?: string }) {
  const { pending } = useFormStatus();
  const de = useLocale().locale === "de";
  return <EditorActions>
    <button data-initial-focus className={buttonClass("secondary")} onClick={close} type="button">{de ? "Abbrechen" : "Cancel"}</button>
    <button className={buttonClass("danger")} disabled={pending} type="submit">{label ?? (de ? "Bestätigen" : "Confirm")}</button>
  </EditorActions>;
}

// The confirmation owns a separate portalled form. Do not submit surrounding editor values.
export function ConfirmPopoverButton({ name, value, ...props }: Omit<Confirmation, "children"> & { name: string; value: string }) {
  return <ConfirmPopoverForm {...props}><input name={name} type="hidden" value={value}/></ConfirmPopoverForm>;
}
