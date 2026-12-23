// Original vector coaching diagrams. Run node scripts/station-diagrams.mjs.
// The immutable migration records the checksums of the checked-in WebP files.
import { readFile } from "node:fs/promises";
import { writeImmutableImageFile } from "../src/server/images/immutable-image-file.mjs";
import { createHash } from "node:crypto";
import sharp from "sharp";

const ink = "#161e2e", red = "#db1637", grey = "#9caabd";
const line = (d, w = 5, color = ink, extra = "") =>
  `<path d="${d}" stroke="${color}" stroke-width="${w}" fill="none" ${extra}/>`;
const dot = (x,y,r,color = ink) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${color}"/>`;
const at = (x,y,s,body,flip = false) => `<g transform="translate(${x},${y}) scale(${flip ? -s : s},${s})">${body}</g>`;
const arrow = (d) => line(d,4,red,'marker-end="url(#end)"');
const dash = (d) => line(d,3,grey,'stroke-dasharray="7 8"');
const repeat = (n,draw) => Array.from({length:n},(_,i) => draw(i)).join("");
const cone = '<path fill="#db1637" d="M-11 9 L-3 -14 H3 L11 9Z"/>' + line("M-6 -1H6",4,"white") + line("M-14 10H14",4);
const feet = "M-9 0L-13 36 -14 73 -23 73 M9 0L13 36 14 73 23 73";
const rest = "M-16 -46 L-22 -19 -21 3 M16 -46 L22 -19 21 3";
const hips = "M-16 -46 L-34 -21 -13 -10 M16 -46 L34 -21 13 -10";
const up = "M-16 -46 L-30 -70 -37 -92 M16 -46 L30 -70 37 -92";
const wide = "M-9 0L-18 36 -28 73 -37 73 M9 0L24 36 39 73 48 73";
function athlete(arms = rest, legs = feet, torso = "M0 0V-46", x = 0, y = -71) {
  return line(legs,12) + line(torso,25) + line(`M${x-15} ${y+25}h30`,13)
    + dot(x,y,14) + line(arms,10,red);
}
const stand = athlete();
const squat = athlete("M-26 -45H29","M-24 0L15 25 0 57H15","M-24 0L-11 -46",-11);
const walk = athlete("M-16 -46 L-29 -19 -18 -3 M16 -46 L22 -19 42 -26",
  "M-9 0L-10 33 -36 60 -27 68 M9 0L31 35 25 69 37 69");
const cross = athlete("M-16 -46 L-6 -17 22 5 M16 -46 L39 -20 40 4",
  "M-9 0L-13 36 -14 73 -23 73 M9 0L24 9 28 44 38 44");
const panels = (...frames) => frames.map((body,i) => {
  const x = 100 + 200*i;
  return line(`M${x-74} 262h148`,4,grey) + at(x,173,1.12,body)
    + (i < frames.length-1 ? arrow(`M${x+78} 145h36`) : "");
}).join("");
const runner = (x,y) => dot(x,y,18,"white") + line(`M${x-15} ${y}h30`,13) + dot(x,y-2,10,red);
const lane = dash("M300 24V292");
// Side views use a lighter line for the far arm and leg.
const supine = (extend) => dot(-65,31,12) + line("M-43 32H15",20)
  + line("M-34 25V-29 M12 24V-19H56",10,grey)
  + line(extend ? "M12 30L50 20 85 23" : "M18 28V-13H61",10)
  + line(extend ? "M-34 27L-89 5" : "M-27 27V-33",10,red);
const crawl = (stride) => dot(58,-14,12) + line("M-36 0L34 -3",21)
  + line(stride ? "M25 0L10 54 M-34 4L-13 37 -48 54" : "M25 0V54 M-38 4V43L-68 54",10,grey)
  + line(stride ? "M-30 4L-45 38 -78 54 M35 -2L65 54H75" : "M-26 4V43L-56 54 M38 0V54H49",10);
const skate = athlete("M-16 -46 L-44 -29 -63 -14 M16 -46 L37 -24 12 -14",
  "M-9 0L-23 32 19 63 26 70 M9 0L18 31 5 70 15 70");
const rope = athlete("M-16 -46L-24 -22 -41 -10 M16 -46L24 -22 41 -10");
const diagrams = {
  "import-dead-bug": panels(at(0,32,.98,supine(false)),at(0,32,.98,supine(true)),at(0,32,.98,supine(false))),
  "import-bear-crawl": panels(at(0,22,.92,crawl(false)),at(0,22,.92,crawl(true)),at(0,22,.92,crawl(false))),
  "import-skater": panels(at(0,7,1,skate,true),at(0,-12,1,athlete(rest,wide)),at(0,7,1,skate)),
  "import-rope": panels(rope+line("M-41 -10 C-116 -158 116 -158 41 -10",3,grey),
    at(0,-16,1,rope)+line("M-41 -26 C-83 111 83 111 41 -26",3,grey),
    rope+line("M-41 -10 Q-79 70 0 46 Q79 70 41 -10",3,grey)),
  "mixed6-lift": panels(athlete("M-15 -46H40"), at(0,16,1,squat), stand),
  "mixed6-hinge": panels(stand, at(0,6,1,athlete("M-6 -39 L5 -15 12 6",
    "M-24 0L12 32 0 67H16","M-24 0L6 -39",18,-62)),stand),
  "mixed6-march": panels(cross, stand, at(0,0,1,cross,true)),
  "mixed6-star": at(145,162,1.34,athlete(hips,wide))
    + dot(368,162,13) + dot(407,162,13,grey)
    + arrow("M407 138V53") + arrow("M431 162H529") + arrow("M407 186V271")
    + [29,295].map(y => dot(407,y,11)).join("") + dot(554,162,11),
  "circuit-jack": panels(stand,athlete("M-67 -46H67",wide),stand),
  "circuit-heel": panels(athlete(hips),athlete(hips,"M-9 0L-13 36 -14 73 -23 73 M9 0L29 37 50 73 59 61"),athlete(hips)),
  "circuit-lunge": panels(stand, at(-12,10,1,athlete("M-16 -46 L-25 -22 0 -33 25 -22 16 -46",
    "M-9 0L-34 32 -60 63 -69 63 M9 0L32 29 32 63 41 63")),stand),
  "circuit-press": panels(athlete("M-16 -46L-32 -24 -30 -48 M16 -46L32 -24 30 -48"),
    athlete("M-16 -46L-19 -95 M16 -46L19 -95"),stand),
  "mixed6-traffic": repeat(3,i => at(75+i*125,0,1,dash("M0 32V286")+runner(0,241)+arrow("M0 211V57")))
    + at(484,162,1.2,athlete("M-16 -46 L-24 -20 -21 1 M16 -46 L35 -67 35 -93")) + line("M411 34H556",7,red),
  "mixed6-ridge": repeat(4,i => at(97+i*135,0,1,line("M0 40V283",7,grey)+runner(0,232)+arrow("M0 202V52"))),
  "mixed6-river": line("M26 160H574",8) + repeat(4,i => at(97+i*135,0,1,runner(0,253)
    + dot(-10,186,8,grey)+dot(10,132,8,red)+arrow("M0 109V46")+(i<3?dash("M67 28V290"):""))),
  "mixed6-bend": lane + repeat(2,i => at(150+300*i,0,1,runner(-44,272)
    + arrow("M-44 245 C-44 142 44 182 44 33") + [-1,1].map(s => at(-44+55*s,202,1,cone)+at(44+55*s,102,1,cone)).join(""))),
  "mixed6-island": lane + repeat(2,i => at(150+300*i,0,1,runner(-21,272)
    + '<rect x="-68" y="106" width="92" height="90" fill="#ffe4ea"/>'
    + [-68,24].map(x => at(x,106,1,cone)+at(x,196,1,cone)).join("")
    + arrow("M6 262H87V44H-23"))),
  "mixed6-echo": at(119,163,1.02,athlete(rest,wide)) + arrow("M181 233h65") + lane
    + at(441,163,1.02,athlete("M-16 -46 L-30 -23 0 -44 30 -23 16 -46"))
    + line("M481 112l14 -9 M481 122h20 M481 132l14 9",4,red),
  "mixed6-post": repeat(4,i => at(76+150*i,173,0.96,i<2 ?
    athlete("M-16 -46 L-34 -23 -12 -48 M16 -46 L34 -23 12 -48") : stand)) + arrow("M70 52H525"),
  "mixed6-wave": repeat(5,i => at(77+111*i,134+18*(i-2)**2,.83,
    i<2 ? athlete(up) : i===2 ? squat : stand)) + arrow("M45 99 Q296 -58 555 99"),
  "club-sheet-mobile": panels(walk,athlete("M-61 -54 L-16 -46 M16 -46 L61 -54")
    +arrow("M-46 -16 A37 37 0 1 1 -47 -91"),at(0,-8,1,athlete(hips,"M-9 0L-16 70 -26 81 M9 0L16 70 26 81"))
    +arrow("M52 72V31")),
  "club-sheet-flip": at(112,172,1.1,squat) + at(260,171,2.4,cone) + arrow("M306 147Q369 69 439 147")
    + '<g transform="translate(494 171) rotate(180) scale(2.4)">'+cone+'</g>',
  "club-sheet-chase": line("M39 37V283 M561 37V283",6,grey) + at(220,172,.93,walk) + at(368,172,.93,walk)
    + arrow("M189 59H306") + arrow("M340 59H519") + dash("M294 93V278"),
};

const directory = "public/generated/exercises/named/stations";
for (const [key, body] of Object.entries(diagrams).sort(([a],[b]) => a.localeCompare(b))) {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="640" viewBox="0 0 600 320">
    <defs><marker id="end" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="4" markerHeight="4" orient="auto">
      <path d="M0 0L10 5 0 10Z" fill="${red}"/></marker></defs>
    <rect width="600" height="320" fill="white"/>
    <g stroke-linecap="round" stroke-linejoin="round">${body}</g></svg>`;
  const png = await sharp(Buffer.from(svg)).png().toBuffer();
  const webp = await sharp(png).webp({ lossless: true, effort: 5 }).toBuffer();
  const destination = `${directory}/${key}-v1.webp`;
  const existing = await readFile(destination).catch((error) => {
    if (error.code !== "ENOENT") throw error;
  });
  if (!existing) await writeImmutableImageFile(destination, webp);
  else if (!existing.equals(webp)) throw new Error(`Neue Bildversion erforderlich für ${key}`);
  console.log(key, createHash("sha256").update(webp).digest("hex"));
}
