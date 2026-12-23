import type { ComponentPropsWithoutRef, ReactNode } from "react";
import { buttonClass, formControlClass } from "./form-styles";

export { buttonBaseClass, buttonVariantClass, buttonClass, choiceButtonClass, formControlClass } from "./form-styles";
export { FormField, FieldHint } from "./form-field";

export { Alert as FormMessage } from "./feedback";

export function FormActions({ children, className = "" }: { readonly children: ReactNode; readonly className?: string }) {
  return <div className={`flex flex-wrap items-center justify-end gap-2 border-t border-[var(--border)] pt-3 ${className}`}>{children}</div>;
}

export function PrimaryFormButton({ children, disabled = false, type = "submit" }: {
  readonly children: ReactNode;
  readonly disabled?: boolean;
  readonly type?: "button" | "submit";
}) {
  return <button className={buttonClass("primary", "px-4")} disabled={disabled} type={type}>{children}</button>;
}

export function InputField({ label, className = "", ...input }: { label: ReactNode } &
  Omit<ComponentPropsWithoutRef<"input">, "children">) {
  return <label className="ui-field">{label}<input className={formControlClass + " " + className} {...input}/></label>;
}

export function NumberField({ label, value, optional, ...input }: {
  label: ReactNode; value?: number; optional?: boolean; name: string;
  min: number; max: number; step?: string; disabled?: boolean;
}) {
  return <InputField label={label} type="number" defaultValue={value ?? ""} required={!optional} {...input}/>;
}
