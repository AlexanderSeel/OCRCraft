export function Disclosure({
  summary,
  children,
  className = "",
  summaryClassName = "",
  open,
  onOpen,
}: {
  readonly summary: React.ReactNode;
  readonly children: React.ReactNode;
  readonly className?: string;
  readonly summaryClassName?: string;
  readonly open?: boolean;
  readonly onOpen?: () => void;
}) {
  return (
    <details className={"ui-disclosure " + className} open={open} onToggle={onOpen ? (event) => { if (event.currentTarget.open) onOpen(); } : undefined}>
      <summary className={summaryClassName}>{summary}</summary>
      {children}
    </details>
  );
}
