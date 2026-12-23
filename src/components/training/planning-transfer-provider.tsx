"use client";

import { createContext, useState, type ReactNode } from "react";
import type { BuilderView } from "./builder-view";
import type { NormalizedTrainingDraftRequest } from "./quick-create-draft-client";

export type Planner = BuilderView | "wizard";
export type GroupSettings = Pick<NormalizedTrainingDraftRequest,
  "audience" | "groupId" | "participantCount" | "durationMinutes" | "location" | "venueId" |
  "organizationMode" | "teamSize" | "groupSplitCount" | "availableEquipment" |
  "availableObstacleExerciseIds" | "avoidBodyRegions"> & { ageRange: string };

interface Transfer {
  target: Planner;
  source: Planner;
  values: GroupSettings;
}
export const TransferContext = createContext<{
  transfer: Transfer | null;
  send: (next: Transfer | null) => void;
} | null>(null);

export function PlanningTransferProvider({ children }: { children: ReactNode }) {
  const [transfer, send] = useState<Transfer | null>(null);
  return <TransferContext.Provider value={{ transfer, send }}>{children}</TransferContext.Provider>;
}
