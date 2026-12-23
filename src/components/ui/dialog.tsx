"use client";

import { useEffect, useEffectEvent, useId, useRef, useSyncExternalStore, type ReactNode } from "react";
import { createPortal } from "react-dom";
import { useLocale } from "@/components/i18n/locale-provider";
import { Icon } from "./icon";

const subscribe = () => () => undefined;
const focusable = "button, [href], input, select, textarea, summary, [tabindex]:not([tabindex='-1'])";

export function Dialog({ title, eyebrow, onClose, size = "compact", children }: {
  title: string;
  eyebrow?: string;
  onClose: () => void;
  size?: "compact" | "wide" | "confirm";
  children: ReactNode;
}) {
  const { dictionary } = useLocale();
  const titleId = useId();
  const panelRef = useRef<HTMLDialogElement>(null);
  const mounted = useSyncExternalStore(subscribe, () => true, () => false);
  const dismiss = useEffectEvent(() => onClose());

  useEffect(() => {
    const panel = panelRef.current;
    if (!mounted || !panel) return;
    const previousActive = document.activeElement as HTMLElement | null;
    panel.showModal();
    panel.querySelector<HTMLElement>("[data-initial-focus]")?.focus();
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.defaultPrevented || panel.querySelector(":popover-open")) return;
      if (event.key === "Escape") {
        event.preventDefault();
        dismiss();
        return;
      }
      if (event.key !== "Tab") return;
      const controls = [...panel.querySelectorAll<HTMLElement>(focusable)]
        .filter(element => element.tabIndex >= 0 && !element.matches(":disabled") && element.getClientRects().length);
      const first = controls[0];
      const last = controls.at(-1);
      if (!first || !last) return;
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); }
      else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); }
    };
    panel.addEventListener("keydown", onKeyDown);
    return () => {
      panel.removeEventListener("keydown", onKeyDown);
      panel.close();
      previousActive?.focus();
    };
  }, [mounted]);

  if (!mounted) return null;
  return createPortal(
    <dialog aria-labelledby={titleId} aria-modal="true" className="ui-dialog" data-size={size} ref={panelRef}
      onCancel={event => { event.preventDefault(); onClose(); }}
      onMouseDown={event => {
        if (event.target !== event.currentTarget) return;
        const rect = event.currentTarget.getBoundingClientRect();
        if (event.clientX < rect.left || event.clientX > rect.right || event.clientY < rect.top || event.clientY > rect.bottom) onClose();
      }}>
      <header className="dialog-heading">
        <div>{eyebrow && <div className="ui-kicker">{eyebrow}</div>}<h2 id={titleId}>{title}</h2></div>
        <button aria-label={dictionary.dialogClose} title={dictionary.close} onClick={onClose} type="button"><Icon name="close"/><span>{dictionary.close}</span></button>
      </header>
      <div className="dialog-content">{children}</div>
    </dialog>, document.body);
}
