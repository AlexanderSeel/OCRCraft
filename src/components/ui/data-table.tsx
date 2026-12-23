import type { Key, ReactNode } from "react";

interface Column<Row> {
  readonly label: string;
  readonly render: (row: Row) => ReactNode;
  readonly align?: "start" | "end";
}

/** One set of cells and controls for both tabular and stacked layouts. */
export function DataTable<Row>({ label, columns, rows, rowKey, empty }: {
  label: string;
  columns: readonly Column<Row>[];
  rows: readonly Row[];
  rowKey: (row: Row) => Key;
  empty: ReactNode;
}) {
  if (!rows.length) return <p className="table-empty">{empty}</p>;
  return <div className="table-frame">
    <table aria-label={label} role="table">
      <thead role="rowgroup">
        <tr role="row">{columns.map(({ label, align }) =>
          <th key={label} role="columnheader" scope="col" data-align={align}>{label}</th>
        )}</tr>
      </thead>
      <tbody role="rowgroup">
        {rows.map((row) => <tr key={rowKey(row)} role="row">
          {columns.map(({ label, render, align }) =>
            <td role="cell" key={label} data-align={align}>
              <span aria-hidden="true" className="cell-caption">{label}</span>
              <div>{render(row)}</div>
            </td>
          )}
        </tr>)}
      </tbody>
    </table>
  </div>;
}
