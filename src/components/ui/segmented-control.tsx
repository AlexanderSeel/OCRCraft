import { useId } from "react";
import { Icon, type IconName } from "./icon";

type Option<T> = { value: T; label: string; compactLabel?: string; icon?: IconName; shortLabel?: string; help?: string; controls?: string };

export function SegmentedControl<T extends string>({ label, options, value, onChange, disabled, className = "" }: {
  label: string;
  options: readonly Option<T>[];
  value: T;
  onChange: (choice: T) => void;
  disabled?: boolean;
  className?: string;
}) {
  const id = useId();
  return <div aria-label={label} role="group" className={"ui-segments " + className}>
    {options.map((option) => <button disabled={disabled} key={option.value} type="button" aria-pressed={option.value === value}
      aria-controls={option.controls} aria-label={option.label} title={option.label}
      aria-describedby={option.help ? id + option.value : undefined} onClick={() => onChange(option.value)}>
      {option.icon && <Icon name={option.icon} size={17} />}
      <span className={option.compactLabel ? "hidden sm:inline" : undefined}>{option.shortLabel ?? option.label}</span>
      {option.compactLabel && <span className="sm:hidden">{option.compactLabel}</span>}
      {option.help && <span className="sr-only" id={id + option.value}>{option.help}</span>}
    </button>)}
  </div>;
}
