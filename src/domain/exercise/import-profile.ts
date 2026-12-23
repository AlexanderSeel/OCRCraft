import type { ExerciseType, ExerciseTrainingGoal } from "./classification";
import type { ExerciseCategory, ExercisePhase } from "./model";

// Provider anatomy terms, kept separate from translated display labels.
const alias: Readonly<Record<string, string>> = Object.fromEntries(
  Object.entries({
    "forearms-grip":
      "forearms|wrists|hands|grip muscles|wrist flexors|wrist extensors",
    "upper-back": "rhomboids|traps|trapezius|upper back|back",
    "lower-back": "spine|lower back",
    "ankles-feet": "ankle stabilizers|ankles|feet",
    hips: "abductors",
    "hip-flexors": "hip flexors",
    abs: "abs|lower abs|abdominals",
    quadriceps: "quads|quadriceps",
    shoulders: "delts|deltoids|shoulders|rear deltoids|rotator cuff",
    chest: "pectorals|upper chest|chest|serratus anterior",
    "full-body": "cardiovascular system",
    neck: "levator scapulae|sternocleidomastoid",
    adductors: "adductors|inner thighs|groin",
    calves: "calves|soleus",
    tibialis: "shins",
    lats: "latissimus dorsi|lats",
    "upper-arms": "brachialis",
  }).flatMap(([k, v]) => v.split("|").map((f) => [f, k])),
);
function region(value: string) {
  const name = value.trim().toLowerCase();
  return alias[name] ?? name;
}

export interface ImportProfile {
  type: ExerciseType;
  category: ExerciseCategory;
  phase: ExercisePhase;
  goals: readonly ExerciseTrainingGoal[];
  patterns: readonly string[];
  primary: string;
  secondary: readonly string[];
}

// Descriptive suggestions for unreviewed records. Never infer eligibility.
export function suggestImportProfile(
  name: string,
  target: string,
  secondary: readonly string[],
): ImportProfile {
  const n = name.toLowerCase().replace(/ \(on (dip-pull-up cage|pull-up cable machine)\)/, "");
  let p = region(target),
    s = secondary.map(region);
  let phase: ExercisePhase = "main",
    goal = "strength",
    type: ExerciseType = "strength",
    category: ExerciseCategory = ["abs", "core", "obliques"].includes(p)
      ? "core"
      : "strength",
    pattern = "";
  if (n === "wheel run") {
    p = "abs";
    s = ["core", "shoulders", "lats"];
  }
  if (n === "roller seated single leg shoulder flexor depresor retractor") {
    p = "shoulders";
    s = ["upper-back", "core"];
  }
  if (/swing 360/.test(n)) {
    s.push("shoulders", "core");
  }
  if (
    /half knee bends|goblet squat|single leg squat|step-up|weighted squat/.test(
      n,
    )
  ) {
    p = "quadriceps";
    s.push("glutes", "calves");
  }
  if (/fast band straight leg deadlift/.test(n)) {
    p = "hamstrings";
    s.push("glutes", "lower-back");
  }
  if (
    /bear crawl|mountain climber|skater hops|high knee against wall/.test(n)
  ) {
    s.push("core", "quadriceps", "glutes");
    if (/crawl|climber/.test(n)) s.push("shoulders");
  }
  if (/two toe touch/.test(n)) {
    p = "hamstrings";
    s = ["lower-back", "calves"];
  }
  if (
    /\b(run|jumps?|step|walk|rope|bike|trainer)\b/.test(n) &&
    p === "full-body"
  )
    s.push("quadriceps", "glutes", "calves");
  if (n === "wheel run" || /rollerout|roller body saw/.test(n)) {
    category = "core";
    pattern = "brace";
  } else if (n === "sphinx") {
    pattern = "hinge";
  } else if (n === "quads") {
    pattern = "squat";
  } else if (n.includes("pelvic tilt into bridge")) {
    pattern = "hinge";
  } else if (n.includes("throw down")) {
    category = "core";
    pattern = n.includes("hanging") ? "hang,brace" : "brace";
  } else if (
    /\bstretch\b|upward facing dog|big toe pose|two toe touch/.test(
      n,
    ) &&
    !/weighted stretch lunge|circles knee/.test(n)
  ) {
    goal = "mobility,recovery";
    category = "cooldown";
    phase = "cooldown";
    type = "mobility";
    pattern = "stretch";
  } else if (
    /circles knee|pelvic tilt|arm circles|arm swing|leg swings|ankle circles|cat stretch|hip circles|neck rotation|wrist circles|^roll /.test(
      n,
    )
  ) {
    goal = "mobility";
    category = "mobility";
    phase = "warmup";
    type = "mobility";
    pattern = "mobility";
  } else if (/bear crawl/.test(n)) {
    goal = "coordination,strength_endurance";
    type = "drill";
    pattern = "crawl";
    category = "ocr-skill";
  } else if (
    /quick feet|skater hops|side shuffle|fast feet|ski step|back and forth step/.test(
      n,
    )
  ) {
    goal = "coordination,speed";
    type = "drill";
    pattern = "agility";
    category = "balance-agility";
  } else if (/jump|hops|burpee/.test(n) && !/pull-up/.test(n)) {
    goal = "coordination,strength_endurance";
    type = "drill";
    pattern = "jump,land";
    category = "balance-agility";
    if (/jump rope|jack jump/.test(n)) {
      goal = "coordination,endurance";
    }
  } else if (/mountain climber/.test(n)) {
    goal = "strength_endurance,endurance";
    type = "drill";
    pattern = "brace";
    category = "core";
  } else if (
    /^(short stride )?run\b|walking on incline|high knee against wall/.test(
      n,
    )
  ) {
    goal = "endurance";
    type = "endurance";
    pattern = n.includes("walking") ? "walk" : "run";
    category = "running";
  } else if (p === "full-body") {
    goal = "endurance";
    type = "endurance";
    pattern = "mixed";
    category = "warmup";
    phase = "warmup";
  } else if (/throw|chest pass|slam/.test(n)) {
    goal = "strength,coordination";
    pattern = "throw";
    category = "throw";
  } else if (/farmer|carry|yoke walk/.test(n)) {
    goal = "strength_endurance,grip";
    pattern = "carry";
    category = "carry-lift";
  } else if (/thruster/.test(n)) pattern = "squat,push";
  else if (/lunge|split squat/.test(n)) pattern = "lunge";
  else if (
    /squat|leg press|step.up|step down|knee bends/.test(n) &&
    !/calf/.test(n)
  )
    pattern = "squat";
  else if (/swing/.test(n)) pattern = "swing";
  else if (
    /deadlift|good morning|hyperextension|back extension|hip thrust|bridge|hip lift|hip extension|clean|snatch/.test(
      n,
    )
  )
    pattern = "hinge";
  else if (/twist|rotation|chop/.test(n)) pattern = "rotate";
  else if (
    /hang|chin.up|pull.up|chinup|pullup/.test(n) &&
    !/pullover/.test(n)
  ) {
    goal = "strength,grip";
    pattern = /hanging|dead hang/.test(n) ? "hang,brace" : "pull,hang";
  } else if (
    /row\b|pull|chin|shrug|reverse fly|face pull|rear delt|curl/.test(n) &&
    category !== "core"
  )
    pattern = "pull";
  else if (
    /push|press|dips?\b|fly\b|triceps extension|kickback|handstand/.test(n)
  )
    pattern = "push";
  else if (
    /plank|hollow|fallout|rollout|flag|planche|l-sit|lever hold/.test(n)
  ) {
    goal = "strength_endurance";
    pattern = "brace";
  } else if (/balance/.test(n)) {
    goal = "balance,coordination";
    pattern = "balance";
    category = "balance-agility";
    type = "skill";
  } else pattern = "mixed";
  if (p === "forearms-grip" && type === "strength") goal = "strength,grip";
  return {
    type,
    category,
    phase,
    goals: goal.split(",") as ExerciseTrainingGoal[],
    patterns: pattern.split(","),
    primary: p,
    secondary: [...new Set(s)].filter((x) => x && x !== p),
  };
}
