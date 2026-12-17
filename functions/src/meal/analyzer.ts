/**
 * KI-Analyse einer Mahlzeit. Austauschbar über ein Interface, damit die
 * restliche Logik ohne echte KI getestet werden kann und lokal ein
 * Demo-Modus zur Verfügung steht (functions/.env: AI_MODE).
 */
import { AnalyzedPosition } from "./schemas.js";

export interface MealAnalyzer {
  readonly mode: "demo" | "vertex";
  /** Liefert die Rohantwort der KI; geprüft wird sie in analyzeMealCore. */
  analyze(imageBase64: string, mimeType: string, text: string | undefined): Promise<unknown>;
}

type Food = Omit<AnalyzedPosition, "grams" | "fromUserText">;

// Nährwerte pro 100 g für den Demo-Modus (gerundete Durchschnittswerte).
const DEMO_FOODS: Record<string, Food> = {
  reis: { name: "Reis, gekocht", kcalPer100g: 130, proteinPer100g: 2.7, carbsPer100g: 28.2, fatPer100g: 0.3 },
  hähnchen: { name: "Hähnchenbrust, gebraten", kcalPer100g: 165, proteinPer100g: 31, carbsPer100g: 0, fatPer100g: 3.6 },
  brokkoli: { name: "Brokkoli, gedünstet", kcalPer100g: 35, proteinPer100g: 2.8, carbsPer100g: 7, fatPer100g: 0.4 },
  olivenöl: { name: "Olivenöl", kcalPer100g: 884, proteinPer100g: 0, carbsPer100g: 0, fatPer100g: 100 },
  butter: { name: "Butter", kcalPer100g: 741, proteinPer100g: 0.7, carbsPer100g: 0.6, fatPer100g: 82 },
};

/** Grobe Umrechnung von Haushaltsmaßen in Gramm (US-04 AK3: gilt als Schätzung). */
const SPOON_GRAMS: Record<string, number> = { el: 10, tl: 4 };

/**
 * Demo-Modus: Ohne Google-Konto nutzbar. Das Foto wird ignoriert; das
 * Ergebnis ist immer dieselbe Reis-Bowl. Grammangaben im Freitext werden
 * aber wie von der echten KI verlangt übernommen (FR-05), damit der
 * komplette Ablauf vorführbar ist.
 *
 * Test-Hilfe: Enthält der Text "kein essen", wird nichts erkannt (US-03 AK3).
 */
export class DemoAnalyzer implements MealAnalyzer {
  readonly mode = "demo" as const;

  async analyze(_image: string, _mime: string, text: string | undefined): Promise<unknown> {
    const t = (text ?? "").toLowerCase();
    if (t.includes("kein essen")) return { positions: [] };

    const positions = new Map<string, AnalyzedPosition>();
    const put = (key: string, grams: number, fromUserText: boolean) =>
      positions.set(key, { ...DEMO_FOODS[key], grams, fromUserText });
    put("reis", 180, false);
    put("hähnchen", 120, false);
    put("brokkoli", 80, false);

    // "150 g Reis" → exakt übernehmen (US-04 AK2)
    for (const m of t.matchAll(/(\d+)\s*g\s+([a-zäöüß]+)/g)) {
      const key = Object.keys(DEMO_FOODS).find((k) => m[2].startsWith(k.slice(0, 4)));
      if (key) put(key, Number(m[1]), true);
    }
    // "1 EL Olivenöl" → in Gramm umrechnen, gilt als Schätzung (US-04 AK3)
    for (const m of t.matchAll(/(\d+)\s*(el|tl)\s+([a-zäöüß]+)/g)) {
      const key = Object.keys(DEMO_FOODS).find((k) => m[3].startsWith(k.slice(0, 4)));
      if (key) put(key, Number(m[1]) * SPOON_GRAMS[m[2]], false);
    }
    return { positions: [...positions.values()] };
  }
}
