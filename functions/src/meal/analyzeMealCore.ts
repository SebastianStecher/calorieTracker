/**
 * Kernlogik von analyzeMeal, unabhängig von Firebase testbar.
 * Ablauf laut architecture.md 6.2: Eingabe prüfen → KI aufrufen → Antwort prüfen.
 */
import { logger } from "firebase-functions";
import { HttpsError } from "firebase-functions/v2/https";

import { MealAnalyzer } from "./analyzer.js";
import { UsageCounter } from "./usageLimit.js";
import { AnalysisResponse, AnalyzeMealInput, AnalyzeMealResult, MAX_IMAGE_BYTES } from "./schemas.js";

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
    if (error instanceof HttpsError && error.code !== "unavailable") throw error;
    // KI gar nicht erreichbar: Versuch zurückgeben, Nutzer:in soll dafür nicht zahlen.
    logger.error("KI-Dienst nicht erreichbar", { error: String(error) });
    await deps.usage.release(uid, date);
    throw error instanceof HttpsError ? error : new HttpsError("unavailable", "Analyse derzeit nicht möglich.");
  }

  // FR-04: Antworten, die nicht exakt dem Schema entsprechen, werden wie
  // "keine Lebensmittel erkannt" behandelt. Die App bekommt nie ungeprüfte Daten.
  const parsed = AnalysisResponse.safeParse(raw);
  if (!parsed.success) {
    logger.warn("KI-Antwort entspricht nicht dem Schema", { issue: parsed.error.issues[0] });
    throw noFoodDetected();
  }
  if (parsed.data.positions.length === 0) throw noFoodDetected();
  return { positions: parsed.data.positions, mode: deps.analyzer.mode, remainingToday: remaining };
}

function parseInput(raw: unknown): AnalyzeMealInput {
  const parsed = AnalyzeMealInput.safeParse(raw);
  if (!parsed.success) {
    throw new HttpsError("invalid-argument", "Ungültige Anfrage: " + parsed.error.issues[0].message);
  }
  // Base64 → Bytes: 4 Zeichen kodieren 3 Bytes.
  const bytes = Math.floor((parsed.data.imageBase64.length * 3) / 4);
  if (bytes > MAX_IMAGE_BYTES) {
    throw new HttpsError("invalid-argument", "Bild zu groß (max. 2 MB, bitte auf 1024 px verkleinern).");
  }
  return parsed.data;
}

/** US-03 AK3: Die App zeigt dazu "Keine Lebensmittel erkannt". */
export function noFoodDetected(): HttpsError {
  return new HttpsError("not-found", "Keine Lebensmittel erkannt.", { reason: "NO_FOOD_DETECTED" });
}
