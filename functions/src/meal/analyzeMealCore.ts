/**
 * Kernlogik von analyzeMeal, unabhängig von Firebase testbar.
 * Ablauf laut architecture.md 6.2: Eingabe prüfen → KI aufrufen → Antwort prüfen.
 */
import { HttpsError } from "firebase-functions/v2/https";

import { MealAnalyzer } from "./analyzer.js";
import { AnalyzeMealInput, AnalyzeMealResult, MAX_IMAGE_BYTES } from "./schemas.js";

export interface CoreDeps {
  analyzer: MealAnalyzer;
}

export async function analyzeMealCore(deps: CoreDeps, rawInput: unknown): Promise<AnalyzeMealResult> {
  const input = parseInput(rawInput);
  const raw = await deps.analyzer.analyze(input.imageBase64, input.mimeType, input.text);
  const positions = (raw as { positions?: AnalyzeMealResult["positions"] }).positions ?? [];
  if (positions.length === 0) throw noFoodDetected();
  return { positions, mode: deps.analyzer.mode };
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
