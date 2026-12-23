// Consolidated imports can retain several generations of translated names.
export const aliasListLimit = 4096;
export const exerciseSummaryLimit = 2000;

export function formatExerciseAliases(names: readonly string[]): string {
  return names.map((name) =>
    /[",]/.test(name) ? '"' + name.replaceAll('"', '""') + '"' : name,
  ).join(", ");
}

/** A single comma-separated row, with double quotes around names containing commas. */
export function parseExerciseAliases(text: string): string[] {
  const names = new Set<string>();
  let name = "";
  let quoted = false;
  for (let i = 0; i < text.length; i++) {
    const char = text[i];
    if (char === '"' && (quoted || (!name.trim() && text.indexOf('"', i + 1) !== -1))) {
      if (quoted && text[i + 1] === '"') {
        name += '"';
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (char === "," && !quoted) {
      if (name.trim()) names.add(name.trim());
      name = "";
    } else {
      name += char;
    }
  }
  if (name.trim()) names.add(name.trim());
  return [...names];
}
