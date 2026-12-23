import type { ReactNode } from "react";
import { choiceButtonClass, buttonClass } from "./form-styles";

type ChoiceProps = {
  selected: boolean;
  onSelect: () => void;
  children: ReactNode;
  description?: ReactNode;
};

export function Choice({ selected, onSelect, children, description }: ChoiceProps) {
  return <button aria-pressed={selected} onClick={onSelect} type="button"
    className={description ? choiceButtonClass(selected ? "primary" : "secondary") : buttonClass("secondary", "ui-toggle")}>
    <span>{children}</span>
    {description && <span>{description}</span>}
  </button>;
}
