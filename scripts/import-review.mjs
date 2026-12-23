import { readFile } from "node:fs/promises";

// The archived source files describe original equipment. A club conversion
// (e.g. cable -> band) does not by itself validate the exercise or its image.
// Compare archived steps even after a club rewrite. Ignore only the two
// templated suffixes from the export. A match is a review lead, never a merge.
export function sourceInstructionKey(instructions) {
  const text = Array.isArray(instructions) ? instructions.join(" ") : instructions?.en ?? "";
  const key = text.toLowerCase().replace(/step:\s*\d+\s*/g, "")
    .replace(/\. (?:maintain [a-z-]+ form throughout|emphasize [a-z-]+ control)\./g, ".")
    .replace(/\s+/g, " ").trim();
  return key.length > 100 ? key : "";
}

async function sourceRecords() {
  const sources = new Map();
  for (const [file, prefix, key, equipment] of [
    ["hasaneyldrm", "https://github.com/hasaneyldrm/exercises-dataset#", "id", "equipment"],
    ["exercisedb", "https://oss.exercisedb.dev/docs#", "exerciseId", "equipments"],
  ]) {
    try {
      const records = JSON.parse(await readFile("data/" + file + "-exercises.json", "utf8"));
      for (const record of records) sources.set(prefix + record[key], {
        gear: [record[equipment]].flat().filter(Boolean),
        target: record.target ?? record.targetMuscles?.[0],
        steps: sourceInstructionKey(record.instructions),
      });
    } catch (error) {
      if (error.code !== "ENOENT") throw error;
    }
  }
  return sources;
}

// Grouping is a review order, never a suitability score or age assignment.
export function reviewLane(name, equipment) {
  if (!equipment.length) return "6 · Check source";
  if (equipment.includes("assisted")) return "5 · Check assistance";
  if (equipment.some((value) => /machine|cable|ergometer|stationary bike/.test(value))) return "5 · Gym setup";
  if (equipment.some((value) => /barbell|dumbbell|weighted|trap bar/.test(value))) return "4 · Load or substitution";
  if (/hang|pull.?up|chin.?up|climb|muscle.?up|lever|planche|handstand|dip\b|dips\b|inverted|flag|plyo|jump|hop\b|sprint|pistol|rope|snatch|clean|swing|clap|kip|ring\b|maltese|throw|slam|skin the cat|drop|suspended|suspension/.test(name)) {
    return "2 · Rig, landing or technique";
  }
  if (equipment.every((value) => value === "body weight")) {
    return /crawl|squat|lunge|step|push.?up|plank|bridge|march|stretch|calf|stride|run|sit.?up|row|knee|hip|crunch|core|burpee|bodyweight|ankle|wrist|balance/.test(name)
      ? "1 · Common bodyweight" : "3 · Other bodyweight";
  }
  return "3 · Portable equipment";
}

export function variantKey(name) {
  return name.toLowerCase().replace(/\s*\((male|female|back pov|side pov|front pov)\)/g, "")
    .replace(/\s+v\.?\s*\d+$/g, "").replace(/[^a-z0-9]/g, "");
}

// Check the actual steps as well as provider labels. A mention can describe
// an alternative, so these signals route to review and never add equipment.
const equipmentWords = [
  ["dumbbell", /\bdumbbells?\b|kurzhantel/i],
  ["barbell", /\bbarbells?\b|langhantel/i],
  ["kettlebell", /\bkettlebells?\b|kugelhantel/i],
  ["cable", /\bcable(s| machine)?\b|kabelzug|seilzug/i],
  ["smith-machine", /\bsmith machine\b|multipresse/i],
  ["bench", /\bbench(es)?\b|\bbank\b|schrägbank|hantelbank|negativbank/i],
  ["towel", /\btowels?\b|handtuch/i],
  ["balance-board", /\bbalance board\b|wackelbrett/i],
  ["stability-ball", /\b(stability|swiss|exercise) ball\b|gymnastikball/i],
  ["suspension-trainer", /\bsuspension (straps?|trainer)\b|schlingentrainer/i],
  ["pullup-bar", /\b(pull[- ]?up|chin[- ]?up) bar\b|klimmzugstange/i],
  ["parallel-bars", /\bparallel bars\b|barrenholme|\bbarren\b/i],
  ["chair", /\bchairs?\b|\bstuhl\b/i],
  ["bar-or-handles", /\bbar or handles\b|stange oder griffe/i],
  ["wheel-roller", /\bab (wheel|roller)\b|hands on (?:the |an? )?wheel\b|bauchroller/i],
  ["bosu-ball", /\bbosu\b/i],
  ["trap-bar", /\b(trap|hex)[ -]bar\b/i],
  ["wall", /\bwall\b|\bwand\b/i],
  ["box", /\bbox\b/i],
  ["resistance-band", /\b(resistance |elastic )?bands?\b|miniband|widerstandsband|gummiband/i],
];

export function unlistedEquipment(steps, stock) {
  const available = new Set((stock ?? []).map((key) => key?.replace(/^external-/, "")));
  if (available.has("hand-towel")) available.add("towel");
  if (Array.from(available).some((key) => key?.endsWith("-bench") || key === "back-extension")) available.add("bench");
  // In German treadmill instructions, “das Band” is the running belt.
  if (available.has("treadmill")) steps = steps?.replace(/\b(?:das (?:langsam laufende )?|auf dem )Band\b/gi, "Laufband");
  return equipmentWords.filter(([key, regex]) => !available.has(key) && regex.test(steps ?? "")).map(([key]) => key);
}

// Compare the source vocabulary with the club's structured body regions.
// A difference can be deliberate, especially for an outdoor adaptation.
const targetRegions = new Map(Object.entries({
  abs: ["abs", "obliques", "core"],
  pectorals: ["chest"], delts: ["shoulders"], "upper back": ["upper-back"],
  traps: ["upper-back", "neck"], forearms: ["forearms-grip"], quads: ["quadriceps"],
  spine: ["lower-back"], abductors: ["hips", "glutes"], "levator scapulae": ["neck", "upper-back"],
  "serratus anterior": ["shoulders", "chest", "upper-back"],
}));

export function muscleCheck(targets, primary, supporting = []) {
  if (!primary?.length) return "missing primary";
  if (!targets.length) return "check source";
  const regions = targets.filter((t) => t !== "cardiovascular system").map((t) => targetRegions.get(t) ?? [t]);
  if (!regions.length) return "non-muscular target";
  const matches = (group, actual) => group.some((value) => actual?.includes(value));
  if (regions.every((group) => matches(group, primary))) return "primary";
  if (regions.every((group) => matches(group, primary) || matches(group, supporting))) return "includes secondary";
  return "compare source";
}

export function ageReview(item, lane) {
  if (item.min_age != null) return item.import_proposal ? "club proposal" : "check existing limit";
  if (item.suitable_for_kids || item.suitable_for_youth || item.suitable_for_adults) return "check audience flag";
  if (item.risk_level === "high" || item.difficulty === "advanced" || item.supervision === "direct") return "check prerequisites and direct supervision";
  if (lane.startsWith("2 ")) return "check skill, height and landing";
  if (lane.startsWith("4 ") || lane.startsWith("5 ")) return "check load and setup";
  return "check movement and supervision";
}

export async function buildImportReview(rows, inventory, illustrated, approved, pairs, repeated, holds) {
  const records = await sourceRecords();
  const sources = await rows(`SELECT DISTINCT e.id::VARCHAR AS id,r.source_url
    FROM exercises e JOIN exercise_source_references r ON r.exercise_id=e.id
    WHERE e.seed_key IS NULL AND NOT e.archived AND r.source_type='dataset'`);
  const steps = new Map((await rows(`SELECT exercise_id::VARCHAR AS id,
    string_agg(instruction, ' ' ORDER BY locale,step_order) AS text FROM exercise_execution_steps
    WHERE locale IN ('de','en') GROUP BY exercise_id`)).map((row) => [row.id, row.text]));
  const original = new Map();
  const targets = new Map();
  const bySteps = new Map();
  for (const source of sources) {
    const values = original.get(source.id) ?? new Set();
    const record = records.get(source.source_url);
    for (const value of record?.gear ?? []) values.add(value);
    if (record?.target) {
      const muscles = targets.get(source.id) ?? new Set();
      muscles.add(record.target);
      targets.set(source.id, muscles);
    }
    if (record?.steps) {
      const group = bySteps.get(record.steps) ?? new Set();
      group.add(source.id);
      bySteps.set(record.steps, group);
    }
    original.set(source.id, values);
  }
  const similarSteps = new Map();
  for (const group of bySteps.values()) {
    if (group.size < 2) continue;
    for (const id of group) {
      const others = similarSteps.get(id) ?? new Set();
      for (const other of group) if (other !== id) others.add(other);
      similarSteps.set(id, others);
    }
  }
  const exact = new Map();
  for (const item of inventory) {
    const key = variantKey(item.canonical_name);
    if (!key) continue;
    const group = exact.get(key) ?? [];
    group.push(item);
    exact.set(key, group);
  }
  const byId = new Map(inventory.map((item) => [item.id, item]));
  const duplicates = new Map();
  for (const {left_id, right_id, reasons} of pairs) {
    for (const [id, other] of [[left_id,right_id],[right_id,left_id]]) {
      const data = duplicates.get(id) ?? { count: 0, priority: [] };
      data.count++;
      if (reasons.startsWith("Outdoor · ")) data.priority.push(other);
      duplicates.set(id,data);
    }
  }
  const sameText = new Set(repeated.flatMap((group) => group.exercise_ids.split(", ")));
  const result = [];
  for (const item of inventory) {
    if (!original.has(item.id)) continue;
    const source = [...original.get(item.id)].sort();
    const matches = (exact.get(variantKey(item.canonical_name)) ?? []).filter((match) => match.id !== item.id);
    const priority = duplicates.get(item.id)?.priority ?? [];
    const others = matches.map((match) => match.id);
    const lane = reviewLane(item.canonical_name.toLowerCase(), source);
    const age = item.min_age;
    const stepMatches = similarSteps.get(item.id) ?? new Set();
    const comparisonIds = [...new Set([...priority, ...others, ...stepMatches])];
    const comparison = comparisonIds.map((id) => byId.get(id)).filter(Boolean);
    // A similar name can identify a useful reference, never an inherited age.
    const unlisted = unlistedEquipment(steps.get(item.id), item.catalog_equipment);
    const equipmentKeys = (item.catalog_equipment ?? []).map((key) => key?.replace(/^external-/, ""));
    const equipmentChanged = source.length === 0 ? "unknown" :
      source.some((value) => !equipmentKeys.includes(
        ({ band: "resistance-band" })[value] ?? value.replaceAll(" ", "-")) &&
        !(value === "body weight" && !item.catalog_equipment?.length));
    const action = comparison.length || sameText.has(item.id) ? "compare variants"
      : item.gym_only ? "review gym original"
      : !source.length ? "check source"
      : unlisted.length ? "check equipment in instructions"
      : equipmentChanged && age == null ? "check outdoor substitution"
      : age == null && (item.supervision === "direct" || item.difficulty === "advanced" || item.risk_level === "high") ? "review prerequisites and supervision"
      : age == null ? "review setup and age"
      : !illustrated.has(item.id) ? "review instructions before illustration"
      : "review content and media";
    const sourceTargets = [...(targets.get(item.id) ?? [])].sort();
    result.push({
      ...item, source_targets: sourceTargets, unlisted_equipment: unlisted,
      muscle_check: muscleCheck(sourceTargets, item.primary_regions, item.supporting_regions),
      target_conflict: (targets.get(item.id)?.size ?? 0) > 1, source_equipment: source, image: illustrated.has(item.id) ? approved.has(item.id) ? "approved" : "review" : "missing",
      planning_hold: holds.has(item.id),
      age_check: ageReview(item, lane),
      lane: item.gym_only ? "7 · Gym only" : item.import_proposal ? "0 · Outdoor proposals" : lane,
      matching_source_steps: stepMatches.size, next_check: action, compare_ids: comparisonIds,
      compare_with: comparison.map((row) => row.canonical_name + (row.min_age == null ? "" : " (" + row.min_age + "+)")),
      open_pairs: duplicates.get(item.id)?.count ?? 0,
      repeated_text: sameText.has(item.id), equipment_changed: equipmentChanged,
    });
  }
  return result.sort((a,b) => a.lane.localeCompare(b.lane) ||
    (a.min_age ?? 100) - (b.min_age ?? 100) || a.canonical_name.localeCompare(b.canonical_name));
}
