"use client";

import { useEffect, useEffectEvent, useRef, useState } from "react";
import type { z } from "zod";
import { useLocale } from "@/components/i18n/locale-provider";
import type { TrainingDraft } from "@/domain/training/draft";
import type { TrainingPhaseRegenerationRequest } from "@/server/training/training-phase-regeneration-schema";
import { SelectionRejected, reviewTrainingDraft, toDraftSelection, type QuickCreateDraftClientInput } from "./quick-create-draft-client";
import { createPlanningSnapshot, readPlanningSnapshot, MAX_RECOVERY_SIZE, type PlanningSnapshot } from "./planning-recovery";

function persistSnapshot<T>(key: string, schema: z.ZodType<T>, serialized: string, saveId: string): boolean {
  try {
    const snapshot = createPlanningSnapshot(schema, JSON.parse(serialized));
    if (!snapshot) return false;
    const raw = JSON.stringify({ ...snapshot, saveId });
    if (raw.length > MAX_RECOVERY_SIZE) return false;
    localStorage.setItem(key, raw);
    return true;
  } catch { return false; }
}

type Selection = TrainingPhaseRegenerationRequest["current"];

interface DraftRecoveryOptions {
  readonly draft: TrainingDraft | null;
  readonly savedId: string | null;
  readonly input: () => QuickCreateDraftClientInput;
  readonly onReviewed: (draft: TrainingDraft) => void;
}

export function usePlanningRecovery<T extends { selection?: Selection }>(
  key: string, schema: z.ZodType<T>, value: object, onRestore: (value: T) => void,
  { draft, savedId, input, onReviewed }: DraftRecoveryOptions,
) {
  const { dictionary } = useLocale();
  const [checking, setChecking] = useState<Selection | null>(null);
  const [reviewError, setReviewError] = useState<string | null>(null);
  const [interrupted, setInterrupted] = useState<{ selection: Selection; inputs: string } | null>(null);
  const inputs = JSON.stringify(value);
  const retrySelection = !draft && interrupted?.inputs === inputs ? interrupted.selection : undefined;
  const selection = checking ?? retrySelection ?? (draft && !savedId ? toDraftSelection(draft) : undefined);
  const serialized = JSON.stringify({ ...value, selection });
  // Read the committed form after restoration, including current equipment and group.
  const review = useEffectEvent((current: Selection, signal: AbortSignal) =>
    reviewTrainingDraft(input(), current, signal, dictionary.recovery.failed));
  const acceptReview = useEffectEvent(onReviewed);
  const rejectReview = useEffectEvent((error: unknown, current: Selection) => {
    if (error instanceof SelectionRejected) {
      setReviewError(error.message);
    } else {
      setInterrupted({ selection: current, inputs });
    }
  });
  useEffect(() => {
    if (!checking) return;
    const controller = new AbortController();
    const { signal } = controller;
    void review(checking, signal).then((result) => {
      if (!signal.aborted) acceptReview(result);
    }).catch((error: unknown) => {
      if (!signal.aborted) rejectReview(error, checking);
    }).finally(() => {
      if (!signal.aborted) setChecking(null);
    });
    return () => controller.abort();
  }, [checking]);
  const retryId = useRef<string | null>(null);
  function saveId() {
    return retryId.current ??= Array.from(crypto.getRandomValues(new Uint8Array(16)), (n) => n.toString(16).padStart(2, "0")).join("");
  }
  const last = useRef(serialized);
  const [storedSerialized, setStoredSerialized] = useState(serialized);
  const [initialized, setInitialized] = useState(false);
  const [pending, setPending] = useState<PlanningSnapshot<T> | null>(null);
  const [status, setStatus] = useState<"idle" | "stored" | "restored" | "unavailable">("idle");
  const committed = useRef<{ key: string; serialized: string; allowed: boolean } | null>(null);
  useEffect(() => { committed.current = { key, serialized, allowed: initialized && !pending }; });
  useEffect(() => {
    const flush = (updateUi = false) => {
      const value = committed.current;
      if (value?.key === key && value.allowed && value.serialized !== last.current) {
        if (persistSnapshot(key, schema, value.serialized, saveId())) {
          last.current = value.serialized;
          if (updateUi) { setStoredSerialized(value.serialized); setStatus("stored"); }
        }
      }
    };
    const onPageHide = () => flush(true);
    window.addEventListener("pagehide", onPageHide);
    return () => { window.removeEventListener("pagehide", onPageHide); flush(); };
  }, [key, schema]);
  useEffect(() => {
    const timer = setTimeout(() => {
      try {
        const raw = localStorage.getItem(key);
        if (raw) {
          const snapshot = readPlanningSnapshot(schema, raw);
          if (snapshot) setPending(snapshot);
          else { localStorage.removeItem(key); setStatus("unavailable"); }
        }
      } catch { setStatus("unavailable"); }
      setInitialized(true);
    }, 0);
    return () => clearTimeout(timer);
  }, [key, schema]);
  useEffect(() => {
    if (!initialized || pending || serialized === last.current) return;
    const timer = setTimeout(() => {
      if (serialized === last.current) return;
      if (persistSnapshot(key, schema, serialized, saveId())) {
        last.current = serialized;
        setStoredSerialized(serialized);
        setStatus("stored");
      } else { setStatus("unavailable"); }
    }, 300);
    return () => clearTimeout(timer);
  }, [initialized, key, pending, schema, serialized]);
  function clear(afterSave = false) {
    if (afterSave) retryId.current = null;
    const baseline = afterSave || retrySelection ? inputs : serialized;
    try { localStorage.removeItem(key); setStatus("idle"); } catch { setStatus("unavailable"); }
    last.current = baseline;
    setStoredSerialized(baseline);
    setPending(null);
    setReviewError(null);
    setInterrupted(null);
  }
  function restore() {
    if (!pending) return;
    retryId.current = pending.saveId ?? null;
    onRestore(pending.value);
    setChecking(pending.value.selection ?? null);
    last.current = JSON.stringify(pending.value);
    setStoredSerialized(last.current);
    setPending(null);
    setStatus("restored");
  }
  const displayStatus: "idle" | "stored" | "restored" | "unavailable" | "saving" = status !== "unavailable" && !pending && serialized !== storedSerialized ? "saving" : status;
  return {
    initialized, saveId, pending, status: displayStatus, restore, clear: () => clear(), saved: () => clear(true),
    checking: Boolean(checking),
    reviewError: retrySelection ? dictionary.recovery.offline : draft ? null : reviewError,
    retry: retrySelection ? () => { setInterrupted(null); setChecking(retrySelection); } : undefined,
  };
}
