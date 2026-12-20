/**
 * Kernlogik von analyzeMeal, unabhängig von Firebase testbar.
 * Ablauf laut architecture.md 6.2: Eingabe prüfen → KI aufrufen → Antwort prüfen.
 */
import { logger } from "firebase-functions";
import { HttpsError } from "firebase-functions/v2/https";

import { MealAnalyzer } from "./analyzer.js";
import { UsageCounter } from "./usageLimit.js";
import {
  AnalysisResponse,
  AnalyzeMealInput,
  AnalyzeMealResult,
  AnalyzedPosition,
  MAX_IMAGE_BYTES,
  matchesImageType,
} from "./schemas.js";

export interface CoreDeps {
  analyzer: MealAnalyzer;
  usage: UsageCounter;
}

export async function analyzeMealCore(deps: CoreDeps, uid: string, rawInput: unknown): Promise<AnalyzeMealResult> {
  // Erst prüfen, dann zählen: Eine ungültige Anfrage verbraucht kein Kontingent.
  const input = parseInput(rawInput);
  // NFR-03: Jeder Versuch zählt, auch ohne Ergebnis, weil auch er Kosten verursacht.
  const { date, remaining } = await deps.usage.reserve(uid);

  let raw: unknown;
  try {
    raw = await deps.analyzer.analyze(input.imageBase64, input.mimeType, input.text);
  } catch (error) {
    throw await handleAnalyzerError(deps, uid, date, error);
  }

  // FR-04: Antworten, die nicht exakt dem Schema entsprechen, werden wie
  // "keine Lebensmittel erkannt" behandelt. Die App bekommt nie ungeprüfte Daten.
  const parsed = AnalysisResponse.safeParse(raw);
  if (!parsed.success) {
    logger.warn("KI-Antwort entspricht nicht dem Schema", { issue: parsed.error.issues[0] });
    throw noFoodDetected();
  }
  if (parsed.data.positions.length === 0) throw noFoodDetected();
  const positions = parsed.data.positions.map((p) => checkUserText(p, input.text));
  return { positions, mode: deps.analyzer.mode, remainingToday: remaining };
}

/**
 * FR-05 nicht nur dem Modell überlassen: "vom Nutzer angegeben" nur dann,
 * wenn die Grammzahl tatsächlich im Freitext vorkommt.
 */
function checkUserText(p: AnalyzedPosition, text: string | undefined): AnalyzedPosition {
  if (!p.fromUserText) return p;
  const numbers: string[] = (text ?? "").match(/\d+/g) ?? [];
  return numbers.includes(String(p.grams)) ? p : { ...p, fromUserText: false };
}

/**
 * Ordnet Fehler beim KI-Aufruf ein (Review analyzeMeal, Fund 4):
 * - eigene HttpsError (z. B. Zeitlimit) unverändert weitergeben; der Versuch zählt
 * - vorübergehende Fehler (Netzwerk, 429, 5xx): "unavailable", Versuch zurückgeben
 * - alles andere (z. B. 403 API nicht aktiviert): Konfigurationsfehler, "internal"
 */
async function handleAnalyzerError(deps: CoreDeps, uid: string, date: string, error: unknown): Promise<HttpsError> {
  if (error instanceof HttpsError) return error;
  const status = (error as { status?: number }).status;
  const transient = status === undefined || status === 429 || status >= 500;
  if (!transient) {
    logger.error("KI-Aufruf fehlgeschlagen (Konfiguration?)", { status, error: String(error) });
    return new HttpsError("internal", "Analyse derzeit nicht möglich.");
  }
  logger.error("KI-Dienst nicht erreichbar", { status, error: String(error) });
  try {
    // Nutzer:in soll für einen Ausfall des Dienstes kein Kontingent verlieren.
    await deps.usage.release(uid, date);
  } catch (releaseError) {
    logger.error("Zähler konnte nicht zurückgesetzt werden", { error: String(releaseError) });
  }
  return new HttpsError("unavailable", "Analyse derzeit nicht möglich.");
}

function parseInput(raw: unknown): AnalyzeMealInput {
  const parsed = AnalyzeMealInput.safeParse(raw);
  if (!parsed.success) {
    throw new HttpsError("invalid-argument", "Ungültige Anfrage: " + parsed.error.issues[0].message);
  }
  // Tatsächliche Byte-Zahl nach dem Dekodieren. Die frühere Schätzung
  // "Länge × 3/4" zählte die Füllzeichen "=" mit und lehnte ein Bild mit
  // genau 2 MB ab, das die App erlaubt (Fehler B-3, docs/testing.md).
  const size = Buffer.byteLength(parsed.data.imageBase64, "base64");
  if (size > MAX_IMAGE_BYTES) {
    throw new HttpsError("invalid-argument", "Bild zu groß (max. 2 MB, bitte auf 1024 px verkleinern).");
  }
  const head = Buffer.from(parsed.data.imageBase64.slice(0, 24), "base64");
  if (!matchesImageType(head, parsed.data.mimeType)) {
    throw new HttpsError("invalid-argument", "Die Datei ist kein Bild im angegebenen Format.");
  }
  return parsed.data;
}

/** US-03 AK3: Die App zeigt dazu "Keine Lebensmittel erkannt". */
export function noFoodDetected(): HttpsError {
  return new HttpsError("not-found", "Keine Lebensmittel erkannt.", { reason: "NO_FOOD_DETECTED" });
}
