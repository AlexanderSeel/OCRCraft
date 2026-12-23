export const buttonBaseClass = "ui-button min-h-11 focus-visible:outline-2 focus-visible:outline-[var(--focus)]";
export const buttonVariantClass = {
  primary: "ui-primary",
  accent: "ui-accent",
  secondary: "ui-secondary",
  danger: "ui-danger",
  ghost: "ui-ghost",
} as const;

export function buttonClass(variant: keyof typeof buttonVariantClass = "primary", className = "") {
  return [buttonBaseClass, buttonVariantClass[variant], className].join(" ").trim();
}

export function choiceButtonClass(variant: keyof typeof buttonVariantClass = "secondary", className = "") {
  return buttonClass(variant, "ui-choice " + className);
}

export const formControlClass = "ui-control aria-invalid:border-[var(--danger)]";
