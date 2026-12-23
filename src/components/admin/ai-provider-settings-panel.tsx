"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { Alert } from "@/components/ui/feedback";
import { InputField } from "@/components/ui/form";
import { CheckOption, EditorActions, EditorSection, FieldGrid } from "@/components/ui/editor";
import { useMemo, useState } from "react";
import { DataTable } from "@/components/ui/data-table";
import { SectionTitle } from "@/components/ui/workspace";
import { Disclosure } from "@/components/ui/disclosure";
import { Dialog } from "@/components/ui/dialog";
import { ActionProgressButton } from "@/components/admin/action-progress-button";
import { ConfirmPopoverButton } from "@/components/ui/confirm-popover-form";
import { formControlClass, buttonClass } from "@/components/ui/form";
import {
  aiCapabilityLabel,
  aiPriorityLabel,
  aiProviderRoutingStateLabel,
  defaultImageModel,
  defaultProviderBaseUrl,
  defaultProviderKeyEnvironment,
  providerKindLabel,
  providerSupportsCapability,
  providerSupportsOAuth,
  type AiCapability,
  type AiProviderAuthMode,
  type AiProviderKind,
} from "@/server/ai/ai-provider-core";
import type { AiProviderSettingsView } from "@/server/ai/ai-provider-settings-repository";
import { getKnownAiModels, type AiModelOption } from "@/server/ai/ai-model-catalog";

interface Props {
  readonly providers: readonly AiProviderSettingsView[];
  readonly saved?: string;
  readonly error?: string;
  readonly saveAction: (formData: FormData) => Promise<void>;
  readonly deleteAction: (formData: FormData) => Promise<void>;
  readonly disconnectOAuthAction: (formData: FormData) => Promise<void>;
}

type EditorTarget = AiProviderSettingsView | "new" | null;

export function AiProviderSettingsPanel({
  providers,
  saved,
  error,
  saveAction,
  deleteAction,
  disconnectOAuthAction,
}: Props) {
  const ui = useScreenCopy();
  const [editor, setEditor] = useState<EditorTarget>(null);
  const routes = useMemo(() => {
    const result: Record<AiCapability, { name: string; priority: number }[]> = {
      training: [],
      exercise_draft: [],
      image: [],
    };
    for (const provider of providers) {
      if (provider.routingState !== "ready") continue;
      for (const assignment of provider.assignments) {
        result[assignment.capability].push({
          name: provider.displayName,
          priority: assignment.priority,
        });
      }
    }
    for (const capability of Object.keys(result) as AiCapability[]) {
      result[capability].sort((a, b) => a.priority - b.priority);
    }
    return result;
  }, [providers]);

  return (
    <section
      className="ui-card ui-panel"
      id="ai-provider-settings"
    >
      <SectionTitle icon="spark" title={ui.t("AI-Provider und Routing")}
        description={ui.t("Lege für jede Aufgabe fest, welche Instanz zuerst zum Einsatz kommt. Bei Ausfall oder erreichtem Limit versucht OCRCraft die nächste Instanz.")}
        actions={
        <button
          className={buttonClass("primary", "px-4")}
          onClick={() => setEditor("new")}
          type="button"
        >
          {ui.t("+ AI hinzufügen")}
        </button>} />

      <Disclosure className="ui-card catalog-tool mt-4 text-sm" summary={ui.t("Wie werden Limits berechnet?")}>
        <strong className="text-[var(--foreground)]">{ui.t("Text-Token-Limit")}</strong> {ui.t("zählt Input- und Output-Tokens im aktuellen Monat –")} <strong className="text-[var(--foreground)]">{ui.t("kein Geldbetrag")}</strong>{ui.t(". Das Request-Limit zählt API-Aufrufe. Für GitHub Copilot ist das Request-Limit maßgeblich, weil der SDK-Adapter keine einheitlichen Tokenzähler liefert.")}
      </Disclosure>

      {saved ? (
        <Alert tone="success" className="mt-4">
          {ui.t("AI-Konfiguration wurde gespeichert.")}
        </Alert>
      ) : null}
      {error ? <ErrorNotice code={error} /> : null}

      <div className="mt-5 grid gap-3 lg:grid-cols-3">
        {(["training","exercise_draft","image"] as const).map((capability) => (
          <div className="ui-inset" key={capability}>
            <div className="text-xs font-black uppercase tracking-[0.1em] text-[var(--muted)]">{ui.label(aiCapabilityLabel(capability))}</div>
            {routes[capability].length ? (
              <ol className="mt-3 grid gap-2">
                {routes[capability].map((route) => (
                  <li className="flex items-center gap-2 text-sm" key={route.name + route.priority}>
                    <span className="rounded-full bg-[var(--surface)] px-2 py-1 text-xs font-black">{ui.label(aiPriorityLabel(route.priority))}</span>
                    <span className="truncate font-bold">{route.name}</span>
                  </li>
                ))}
              </ol>
            ) : (
              <p className="mt-3 text-sm text-[var(--muted)]">{ui.t("Keine einsatzbereite AI zugewiesen.")}</p>
            )}
          </div>
        ))}
      </div>

      <DataTable label={ui.t("AI-Instanzen")} rows={providers} rowKey={(provider) => provider.id}
        empty="Noch keine AI-Instanz angelegt." columns={[
        { label: "AI", render: (provider) => <>
          <div className="font-black">{provider.displayName}</div>
          <div className="mt-1 text-xs text-[var(--muted)]">{ui.label(providerKindLabel(provider.providerKind))}</div>
        </> },
        { label: ui.t("Modelle"), render: (provider) => <>
          <div><span className="text-xs text-[var(--muted)]">Text:</span> <strong>{provider.textModelId || "—"}</strong></div>
          <div className="mt-1"><span className="text-xs text-[var(--muted)]">{ui.t("Bild:")}</span> <strong>{provider.imageModelId || "—"}</strong></div>
        </> },
        { label: ui.t("Verwendung"), render: (provider) => <>
          <div className="flex max-w-[330px] flex-wrap gap-1.5">
            {provider.assignments.length ? provider.assignments
              .slice()
              .sort((a, b) => a.priority - b.priority)
              .map((assignment) => (
                <span className="rounded-full border border-[var(--border)] bg-[var(--surface-subtle)] px-2 py-1 text-xs font-bold" key={assignment.capability}>
                  {ui.label(aiCapabilityLabel(assignment.capability))} · {ui.label(aiPriorityLabel(assignment.priority))}
                </span>
              )) : <span className="text-xs text-[var(--muted)]">{ui.t("nicht zugewiesen")}</span>}
          </div>
        </> },
        { label: ui.t("Verbrauch Monat"), render: (provider) => <>
          <div>{formatNumber(provider.usage.requests)} Requests</div>
          <div>{formatNumber(provider.usage.totalTokens)} {ui.t("Text-Tokens")}</div>
          <div>{formatNumber(provider.usage.images)} {ui.t("Bilder")}</div>
        </> },
        { label: ui.t("Zugang"), render: (provider) => <>
          {provider.authMode === "oauth"
            ? <span className={provider.hasOAuthCredential ? "font-black text-[var(--success-foreground)]" : "font-black text-[var(--danger)]"}>{provider.hasOAuthCredential ? ui.t("OAuth verbunden") : ui.t("OAuth nicht verbunden")}</span>
            : provider.authMode === "encrypted_key"
              ? <span>{provider.hasStoredApiKey ? ui.t("gespeicherter Key") : ui.t("Key fehlt")}</span>
              : <span>{provider.environmentKeyAvailable ? ui.t("ENV verfügbar") : ui.t("ENV fehlt")}</span>}
        </> },
        { label: "Status", render: (provider) => <>
          <span className={routingStateClassName(provider.routingState)}>
            {ui.label(aiProviderRoutingStateLabel(provider.routingState))}
          </span>
        </> },
        { label: ui.t("Aktion"), align: "end", render: (provider) => <>
          <button
            className={buttonClass("secondary", "min-h-9 px-3 text-xs")}
            onClick={() => setEditor(provider)}
            type="button"
          >
            {ui.t("Bearbeiten")}
          </button>
        </> },
      ]} />

      {editor ? (
        <Dialog
          eyebrow={ui.t("AI Provider")} size="wide"
          onClose={() => setEditor(null)}
          title={editor === "new" ? ui.t("AI hinzufügen") : editor.displayName + " bearbeiten"}
        >
          <AiProviderEditor
            deleteAction={deleteAction}
            disconnectOAuthAction={disconnectOAuthAction}
            onClose={() => setEditor(null)}
            provider={editor === "new" ? null : editor}
            saveAction={saveAction}
          />
        </Dialog>
      ) : null}
    </section>
  );
}

function AiProviderEditor({
  provider,
  saveAction,
  deleteAction,
  disconnectOAuthAction,
  onClose,
}: {
  readonly provider: AiProviderSettingsView | null;
  readonly saveAction: (formData: FormData) => Promise<void>;
  readonly deleteAction: (formData: FormData) => Promise<void>;
  readonly disconnectOAuthAction: (formData: FormData) => Promise<void>;
  readonly onClose: () => void;
}) {
  const ui = useScreenCopy();
  const initialKind = provider?.providerKind ?? "openai";
  const [providerKind, setProviderKind] = useState<AiProviderKind>(initialKind);
  const [baseUrl, setBaseUrl] = useState(provider?.baseUrl ?? defaultProviderBaseUrl(initialKind) ?? "");
  const [authMode, setAuthMode] = useState<AiProviderAuthMode>(provider?.authMode ?? "environment");
  const [apiKeyEnv, setApiKeyEnv] = useState(provider?.apiKeyEnv ?? defaultProviderKeyEnvironment(initialKind) ?? "");
  const [apiKey, setApiKey] = useState("");
  const [models, setModels] = useState<readonly AiModelOption[]>(getKnownAiModels(initialKind));
  const [modelWarning, setModelWarning] = useState<string | null>(null);
  const [modelCheck, setModelCheck] = useState<string | null>(
    getKnownAiModels(initialKind).length > 0
      ? String(getKnownAiModels(initialKind).length) + " bekannte Modelle verfügbar"
      : null,
  );
  const [loadingModels, setLoadingModels] = useState(false);
  const supportsImage = providerSupportsCapability(providerKind, "image");
  const supportsOAuth = providerSupportsOAuth(providerKind);
  const assignment = (capability: AiCapability) => provider?.assignments.find((item) => item.capability === capability);

  function changeKind(next: AiProviderKind) {
    setProviderKind(next);
    setBaseUrl(defaultProviderBaseUrl(next) ?? "");
    setApiKeyEnv(defaultProviderKeyEnvironment(next) ?? "");
    if (!providerSupportsOAuth(next) && authMode === "oauth") setAuthMode("environment");
    const known = getKnownAiModels(next);
    setModels(known);
    setModelWarning(null);
    setModelCheck(known.length > 0 ? String(known.length) + " bekannte Modelle verfügbar" : null);
  }

  async function loadModels() {
    setLoadingModels(true);
    setModelWarning(null);
    try {
      const response = await fetch("/api/admin/ai/models", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          instanceId: provider?.providerKind === providerKind ? provider.id : null,
          providerKind,
          baseUrl,
          authMode,
          apiKeyEnv,
          apiKey: apiKey || null,
        }),
      });
      const payload = await response.json() as {
        readonly models?: readonly AiModelOption[];
        readonly warning?: string | null;
        readonly live?: boolean;
        readonly message?: string;
      };
      if (!response.ok) throw new Error(payload.message || ui.t("Modelle konnten nicht geladen werden."));
      const nextModels = payload.models ?? [];
      setModels(nextModels);
      setModelWarning(payload.warning ?? null);
      setModelCheck(payload.live
        ? "Verbindung erfolgreich · " + String(nextModels.filter((model) => model.source === "live").length) + " Modelle live geladen"
        : nextModels.length > 0
          ? ui.t("Live-Verbindung nicht verfügbar · bekannte Modelle bleiben auswählbar")
          : ui.t("Keine Modelle verfügbar"));
    } catch (error) {
      setModelWarning(error instanceof Error ? error.message : ui.t("Modelle konnten nicht geladen werden."));
      setModelCheck(ui.t("Verbindungsprüfung fehlgeschlagen"));
    } finally {
      setLoadingModels(false);
    }
  }

  const textModels = models.filter((model) => model.supportsText);
  const imageModels = models.filter((model) => model.supportsImage);

  return (
    <form action={async (formData) => { await saveAction(formData); onClose(); }} className="editor-stack">
      {provider ? <input name="id" type="hidden" value={provider.id} /> : null}

      <FieldGrid>
        <label className="ui-field">
          Provider
          <select
            className={formControlClass}
            name="providerKind"
            onChange={(event) => changeKind(event.target.value as AiProviderKind)}
            value={providerKind}
          >
            <option value="openai">OpenAI</option>
            <option value="gemini">Google Gemini</option>
            <option value="anthropic">Anthropic Claude</option>
            <option value="copilot">GitHub Copilot</option>
            <option value="openai-compatible">{ui.t("OpenAI-kompatibel / lokal")}</option>
          </select>
        </label>
        <InputField
          defaultValue={provider?.displayName ?? ui.label(providerKindLabel(providerKind))}
          label={ui.t("Anzeigename")}
          name="displayName"
          placeholder={ui.t("z. B. Copilot Training Primär")}
        />
      </FieldGrid>

      <CheckOption defaultChecked={provider?.enabled ?? true} name="enabled">{ui.t("AI-Instanz aktivieren")}</CheckOption>

      <FieldGrid>
        <label className="ui-field">
          Base URL
          <input
            className={formControlClass}
            disabled={providerKind !== "openai-compatible"}
            name="baseUrl"
            onChange={(event) => setBaseUrl(event.target.value)}
            placeholder={providerKind === "copilot" ? ui.t("wird vom Copilot SDK verwaltet") : "https://..."}
            value={baseUrl}
          />
          {providerKind !== "openai-compatible" ? <span className="text-xs font-normal text-[var(--muted)]">{providerKind === "copilot" ? ui.t("Der offizielle Copilot SDK verwaltet den Endpunkt.") : ui.t("Standard-URL wird automatisch verwaltet.")}</span> : null}
        </label>
        <div className="grid content-start gap-2">
          <span className="text-sm font-bold">{ui.t("Verbindung und Modelle")}</span>
          <button
            className={buttonClass("secondary", "px-4")}
            disabled={loadingModels}
            onClick={loadModels}
            type="button"
          >
            {loadingModels ? ui.t("Provider wird geprüft …") : ui.t("Verbindung prüfen & Modelle aktualisieren")}
          </button>
          {modelCheck ? <span className="text-xs font-bold text-[var(--foreground)]">{modelCheck}</span> : null}
          {modelWarning ? <span className="text-xs text-[var(--warning)]">{modelWarning}</span> : null}
        </div>
      </FieldGrid>

      <datalist id={"text-models-" + (provider?.id ?? "new")}>
        {textModels.map((model) => <option key={model.id} value={model.id}>{model.label}</option>)}
      </datalist>
      <datalist id={"image-models-" + (provider?.id ?? "new")}>
        {imageModels.map((model) => <option key={model.id} value={model.id}>{model.label}</option>)}
      </datalist>

      <SectionTitle as="h3" title={ui.t("Modelle und Funktionen")} icon="spark" />
      <FieldGrid>
        <label className="ui-field">
          {ui.t("Textmodell")}
          <input
            className={formControlClass}
            defaultValue={provider?.textModelId ?? ""}
            list={"text-models-" + (provider?.id ?? "new")}
            name="textModelId"
            placeholder={ui.t("Modell auswählen oder ID eingeben")}
          />
          <span className="text-xs font-normal text-[var(--muted)]">{ui.t("Für Training und Übungsentwürfe.")}</span>
        </label>
        <label className="ui-field">
          {ui.t("Bildmodell")}
          <input
            className={formControlClass}
            defaultValue={provider?.imageModelId ?? defaultImageModel(providerKind) ?? ""}
            disabled={!supportsImage}
            list={"image-models-" + (provider?.id ?? "new")}
            name="imageModelId"
            placeholder={supportsImage ? ui.t("Bildmodell auswählen oder ID eingeben") : ui.t("für diesen Adapter nicht verfügbar")}
          />
          <span className="text-xs font-normal text-[var(--muted)]">{ui.t("Bildgenerierung bleibt derzeit auf OpenAI/OpenAI-kompatible Images-Endpunkte begrenzt.")}</span>
        </label>
      </FieldGrid>

      <fieldset className="ui-inset">
        <legend className="px-1 text-sm font-black">{ui.t("Funktionszuweisung und Priorität")}</legend>
        <p className="mb-3 text-xs leading-5 text-[var(--muted)]">{ui.t("Kleinere Prioritätszahl wird zuerst verwendet. Beispiel: P1 → P2 → P3.")}</p>
        <div className="grid gap-3 md:grid-cols-3">
          <CapabilityAssignment capability="training" existing={assignment("training")} />
          <CapabilityAssignment capability="exercise_draft" existing={assignment("exercise_draft")} />
          <CapabilityAssignment capability="image" disabled={!supportsImage} existing={assignment("image")} />
        </div>
      </fieldset>

      <SectionTitle as="h3" title={ui.t("Zugangsdaten")} icon="shield" />
      <FieldGrid>
        <label className="ui-field">
          {ui.t("Zugang")}
          <select
            className={formControlClass}
            name="authMode"
            onChange={(event) => setAuthMode(event.target.value as AiProviderAuthMode)}
            value={authMode}
          >
            <option value="environment">{ui.t("Umgebungsvariable")}</option>
            <option value="encrypted_key">{ui.t("Verschlüsselter Key in DuckDB")}</option>
            {supportsOAuth ? <option value="oauth">{ui.t("Provider-Login / OAuth")}</option> : null}
          </select>
        </label>
        <label className="ui-field">
          {ui.t("Umgebungsvariable")}
          <input
            className={formControlClass}
            disabled={authMode !== "environment"}
            name="apiKeyEnv"
            onChange={(event) => setApiKeyEnv(event.target.value)}
            value={apiKeyEnv}
          />
        </label>
      </FieldGrid>

      {authMode === "oauth" ? (
        <div className="ui-inset">
          <div className="font-black">{providerKind === "copilot" ? ui.t("GitHub Copilot verbinden") : ui.t("Google Gemini verbinden")}</div>
          {!provider || provider.providerKind !== providerKind ? (
            <p className="mt-2 text-sm text-[var(--muted)]">{ui.t("Speichere die AI-Instanz zuerst. Danach kann der Provider-Login gestartet werden.")}</p>
          ) : !provider.oauthClientConfigured ? (
            <p className="mt-2 text-sm text-[var(--danger)]">{ui.t("OAuth-App oder OCRCRAFT_AI_SECRET_KEY ist serverseitig noch nicht vollständig konfiguriert. Details stehen in docs/operations.md.")}</p>
          ) : provider.hasOAuthCredential ? (
            <div className="mt-3 flex flex-wrap items-center justify-between gap-3">
              <span className="text-sm font-black text-[var(--success-foreground)]">{ui.t("Verbunden")}{provider.oauthExpiresAt ? " · Tokenablauf " + provider.oauthExpiresAt : ""}</span>
              <button
                className={buttonClass("secondary", "min-h-10 px-3 text-xs")}
                formAction={disconnectOAuthAction}
                name="id"
                type="submit"
                value={provider.id}
              >
                {ui.t("OAuth trennen")}
              </button>
            </div>
          ) : (
            <a
              className={buttonClass("primary", "mt-3")}
              href={"/api/admin/ai/oauth/start?instanceId=" + encodeURIComponent(provider.id)}
            >
              {providerKind === "copilot" ? ui.t("Mit GitHub verbinden") : ui.t("Mit Google verbinden")}
            </a>
          )}
        </div>
      ) : null}

      <label className="ui-field">
        {ui.t("Neuen API-Key speichern")}
        <input
          autoComplete="new-password"
          className={formControlClass}
          disabled={authMode !== "encrypted_key" || !(provider?.keyStorageAvailable ?? true)}
          name="apiKey"
          onChange={(event) => setApiKey(event.target.value)}
          placeholder={provider?.keyStorageAvailable === false ? "OCRCRAFT_AI_SECRET_KEY fehlt" : ui.t("wird nicht angezeigt oder zurückgegeben")}
          type="password"
          value={apiKey}
        />
      </label>

      {provider?.hasStoredApiKey && authMode === "encrypted_key" ? (
        <label className="flex items-center gap-2 text-xs font-bold">
          <input name="clearStoredApiKey" type="checkbox" />
          {ui.t("Gespeicherten API-Key löschen")}
        </label>
      ) : null}

      <EditorSection title={ui.t("Monatliche Limits und Nutzung")} icon="clock">
      <FieldGrid>
        <InputField
          defaultValue={provider?.monthlyTextTokenLimit == null ? "" : String(provider.monthlyTextTokenLimit)}
          inputMode="numeric"
          label={ui.t("Monatliches Text-Token-Limit")}
          name="monthlyTextTokenLimit"
          placeholder={providerKind === "copilot" ? ui.t("für Copilot Request-Limit verwenden") : ui.t("kein Limit")}
        />
        <InputField
          defaultValue={provider?.monthlyRequestLimit == null ? "" : String(provider.monthlyRequestLimit)}
          inputMode="numeric"
          label={ui.t("Monatliches Request-Limit")}
          name="monthlyRequestLimit"
          placeholder={ui.t("kein Limit")}
        />
      </FieldGrid>

      {provider ? (
        <div className="ui-inset p-3">
          <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{ui.t("Aktueller Monat")}</div>
          <div className="mt-2 grid grid-cols-3 gap-2 text-xs">
            <Metric label="Requests" value={formatNumber(provider.usage.requests)} />
            <Metric label={ui.t("Text-Tokens")} value={formatNumber(provider.usage.totalTokens)} />
            <Metric label={ui.t("Bilder")} value={formatNumber(provider.usage.images)} />
          </div>
        </div>
      ) : null}

      </EditorSection>
      <EditorActions secondary={provider && (
            <ConfirmPopoverButton action={deleteAction} confirmLabel={ui.t("AI entfernen")} description={ui.t("Die AI-Instanz, ihre Zuordnungen und gespeicherten Einstellungen werden entfernt.")} name="id" title={ui.t("AI-Instanz entfernen?")} triggerClassName={buttonClass("danger")} triggerLabel={ui.t("AI entfernen")} value={provider.id} />
          )}>
          <button className={buttonClass("secondary", "px-4")} onClick={onClose} type="button">{ui.t("Abbrechen")}</button>
          <ActionProgressButton className={buttonClass("primary")} pendingLabel={ui.t("AI-Einstellungen werden gespeichert …")}>{ui.t("Speichern")}</ActionProgressButton>
        </EditorActions>
    </form>
  );
}

function CapabilityAssignment({
  capability,
  existing,
  disabled = false,
}: {
  readonly capability: AiCapability;
  readonly existing?: { readonly priority: number };
  readonly disabled?: boolean;
}) {
  const ui = useScreenCopy();
  return (
    <div className={"rounded-lg border border-[var(--border)] bg-[var(--surface)] p-3 " + (disabled ? "opacity-60" : "")}>
      <label className="flex items-center gap-2 text-sm font-black">
        <input defaultChecked={Boolean(existing)} disabled={disabled} name={"assign_" + capability} type="checkbox" />
        {ui.label(aiCapabilityLabel(capability))}
      </label>
      <label className="mt-2 grid gap-1 text-xs font-bold">
        {ui.t("Priorität")}
        <input
          className={formControlClass}
          defaultValue={existing?.priority ?? 10}
          disabled={disabled}
          min={1}
          name={"priority_" + capability}
          type="number"
        />
      </label>
    </div>
  );
}


function Metric({ label, value }: { readonly label: string; readonly value: string }) {
  return (
    <div className="rounded-lg bg-[var(--surface)] p-2">
      <div className="text-[var(--muted)]">{label}</div>
      <div className="mt-0.5 font-black">{value}</div>
    </div>
  );
}

function ErrorNotice({ code }: { readonly code: string }) {
  const ui = useScreenCopy();
  const message = code === "permission"
    ? ui.t("Keine Berechtigung. AI-Einstellungen dürfen nur Admins oder Super-Admins ändern.")
    : code === "secret"
    ? ui.t("API-Key oder OAuth-Token konnte nicht gespeichert werden, weil OCRCRAFT_AI_SECRET_KEY nicht gesetzt ist.")
    : code === "provider"
      ? ui.t("Provider oder AI-Instanz ist ungültig.")
      : code === "oauth-config"
        ? ui.t("OAuth ist für diesen Provider noch nicht vollständig serverseitig konfiguriert.")
        : code === "oauth"
          ? ui.t("Provider-Login konnte nicht abgeschlossen werden.")
          : code === "config"
            ? ui.t("Die AI-Konfiguration ist unvollständig. Prüfe Modelle, URL und Funktionszuweisungen.")
            : ui.t("AI-Einstellungen konnten nicht gespeichert werden.");
  return <Alert tone="danger" className="mt-4">{message}</Alert>;
}

function routingStateClassName(state: AiProviderSettingsView["routingState"]): string {
  if (state === "ready") {
    return "rounded-full bg-[var(--success-bg)] px-2.5 py-1 text-xs font-black text-[var(--success-foreground)]";
  }
  if (state === "inactive" || state === "unassigned") {
    return "rounded-full bg-[var(--surface-subtle)] px-2.5 py-1 text-xs font-black text-[var(--muted)]";
  }
  return "rounded-full bg-[var(--danger-bg)] px-2.5 py-1 text-xs font-black text-[var(--danger)]";
}

function formatNumber(value: number): string {
  return new Intl.NumberFormat("de-DE").format(value);
}
