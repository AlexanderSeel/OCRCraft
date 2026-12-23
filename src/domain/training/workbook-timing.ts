export interface WorkbookTime {
  readonly rowNumber: number;
  readonly startMinute: number | null;
  readonly total: number | null;
}

export function workbookDurations(rows: readonly WorkbookTime[], finalMinutes?: number) {
  const totals = new Set(rows.flatMap(({ total }) => total == null ? [] : [total]));
  if (totals.size > 1 || rows[0]?.startMinute !== 0) return null;
  const [total] = totals;
  const result: number[] = [];
  for (const [index, row] of rows.entries()) {
    const start = row.startMinute;
    if (start == null || !Number.isInteger(start)) return null;
    const end = index === rows.length - 1
      ? (finalMinutes == null ? total : start + finalMinutes)
      : rows[index + 1].startMinute;
    if (end == null || !Number.isInteger(end) || end <= start || end > 180) return null;
    result.push(end - start);
  }
  return result;
}
