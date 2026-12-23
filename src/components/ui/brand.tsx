import { Icon } from "./icon";

export function Brand({ compact = false }: { compact?: boolean }) {
  return <span className="flex items-center gap-2.5 text-xl font-black tracking-tight">
    <span className="grid size-9 shrink-0 place-items-center rounded-xl bg-[var(--logo)] text-white"><Icon name="mark" size={27} /></span>
    {compact ? <span className="sr-only">OCRCraft</span> : "OCRCraft"}
  </span>;
}
