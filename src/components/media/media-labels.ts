export function reviewLabel(value: string): string {
  if (value === "approved") return "Freigegeben";
  if (value === "rejected") return "Abgelehnt";
  return "Review offen";
}

export function rightsLabel(value: string): string {
  if (value === "approved") return "Geprüft";
  if (value === "restricted") return "Eingeschränkt";
  return "Noch zu prüfen";
}

export function formatJobTime(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return new Intl.DateTimeFormat("de-DE", {
    dateStyle: "short",
    timeStyle: "short",
    timeZone: "Europe/Berlin",
  }).format(date);
}
