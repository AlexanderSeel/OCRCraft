const paths = {
  run: "M16 4a1.7 1.7 0 1 1-3.4 0 1.7 1.7 0 1 1 3.4 0ZM4 11l3-4 5 1 4 4 5-2M12 8l-3 6 6 2 2 5M3 20l5-2 1-4",
  team: "M14 8a4 4 0 1 1-8 0 4 4 0 0 1 8 0ZM3 20v-1a6 5 0 0 1 6-5h2a6 5 0 0 1 6 5v1M17 5a3 3 0 0 1 0 6m1 3c3 1 3 3 3 5",
  ball: "M21.5 12a9.5 9.5 0 1 1-19 0 9.5 9.5 0 0 1 19 0ZM3 12h18M12 3v18M6 5c5 4 5 10 0 14M18 5c-5 4-5 10 0 14",
  wall: "M2 20 10 4h4l8 16M8 8h8M6 12h12M4 16h16M6 20l6-12 6 12",
  mountain: "m2 19 8-15 5 9 2-4 5 10H2Zm5-9 3 2 3-2",
  spark: "m10 4 2.5 6.5L19 13l-6.5 2.5L10 22l-2.5-6.5L1 13l6.5-2.5L10 4ZM19 2v6m-3-3h6",
  help: "M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0ZM9 9a3 3 0 1 1 5 2l-2 2v1m0 3h.01",
  upload: "M4 15v5h16v-5M12 16V4M7 9l5-5 5 5",
  home: "M3 10.5 12 3l9 7.5V21h-6v-7H9v7H3z",
  check: "m4 12 5 5L20 6",
  shield: "M12 3 4 6v5q0 7 8 10 8-3 8-10V6l-8-3ZM8 12l3 3 5-6",
  mark: "M2 19 10 5h4L6 19H2Zm7 0 8-14 5 9h-4l-1-2-4 7H9Z",
  close: "M5 5l14 14M19 5 5 19",
  add: "M12 5v14M5 12h14",
  arrow: "M4 12h16m-6-6 6 6-6 6",
  next: "m9 6 6 6-6 6",
  plan: "M5 5h14v16H5zM9 3v4m6-4v4M8 11h8m-8 4h5",
  template: "M3 4h7v7H3zM14 4h7v7h-7zM3 15h7v5H3zM14 15h7v5h-7z",
  manual: "m4 16 12-12 4 4L8 20H4zM14 6l4 4",
  list: "M4 6h1m4 0h11M4 12h1m4 0h11M4 18h1m4 0h11",
  small: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z",
  large: "M3 5h18v14H3zM3 15l4-4 4 4 4-5 6 6",
  detail: "M4 4h16v16H4zM4 12h16M8 16h6",
  print: "M6 9V3h12v6M6 17H3V9h18v8h-3M6 14h12v7H6zM17 11h1",
  combine: "M4 5h4c4 0 4 7 8 7h4m-4-4 4 4-4 4M4 19h4c2 0 3-2 4-4",
  clock: "M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 7v5l3 2",
  filter: "M4 7h3m4 0h9M4 17h9m4 0h3M7 5h4v4H7zm6 10h4v4h-4z",
  settings: "M5 6h14M5 12h14M5 18h14M9 4v4m6 2v4m-6 2v4",
} as const;

export type IconName = keyof typeof paths;
export function Icon({ name, size = 20 }: { name: IconName; size?: number }) {
  const logo = name === "mark";
  return <svg aria-hidden="true" width={size} height={size} viewBox="0 0 24 24" fill={logo ? "currentColor" : "none"}>
    <path d={paths[name]} stroke={logo ? "none" : "currentColor"} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round" />
  </svg>;
}
