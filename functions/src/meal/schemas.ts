/**
 * Datenformate von analyzeMeal (architecture.md, 6.2).
 *
 * Die zod-Schemas sind die einzige Quelle für die Formate: Sie prüfen die
 * Eingabe der App und die Antwort der KI (FR-04).
 */
import { z } from "zod";

/** Max. Größe des Bildes nach Base64-Dekodierung (1024 px JPEG ≈ 100–300 KB). */
export const MAX_IMAGE_BYTES = 2 * 1024 * 1024;

/** Max. Länge des Freitexts (US-04 AK1). */
export const MAX_TEXT_LENGTH = 500;

export const AnalyzeMealInput = z.object({
  // z.base64() lehnt auch Data-URLs ("data:image/jpeg;base64,...") ab.
  imageBase64: z.base64("Bild ist kein gültiges Base64"),
  mimeType: z.enum(["image/jpeg", "image/png", "image/webp"]),
  text: z.string().max(MAX_TEXT_LENGTH).optional(),
});
export type AnalyzeMealInput = z.infer<typeof AnalyzeMealInput>;

/** Eine erkannte Position mit Nährwerten pro 100 g (FR-04). */
export const AnalyzedPosition = z
  .object({
    name: z.string().min(1).max(80),
    // Sprachmodelle liefern ganze Zahlen oft als 150.0; runden statt verwerfen.
    grams: z.number().min(1).max(5000).transform(Math.round),
    kcalPer100g: z.number().min(0).max(900),
    proteinPer100g: z.number().min(0).max(100),
    carbsPer100g: z.number().min(0).max(100),
    fatPer100g: z.number().min(0).max(100),
    fromUserText: z.boolean(),
  })
  // 100 g Lebensmittel können nicht mehr als 100 g Makronährstoffe enthalten
  // (kleine Toleranz für Rundung).
  .refine((p) => p.proteinPer100g + p.carbsPer100g + p.fatPer100g <= 105, "Makros über 100 g pro 100 g");
export type AnalyzedPosition = z.infer<typeof AnalyzedPosition>;

/** Erwartete Antwort der KI. Daraus wird auch die Formatvorgabe an Gemini erzeugt. */
export const AnalysisResponse = z.object({
  positions: z.array(AnalyzedPosition).max(20),
});

export interface AnalyzeMealResult {
  positions: AnalyzedPosition[];
  /** "demo" = feste Beispielwerte, "vertex" = echte KI. Die App zeigt das an. */
  mode: "demo" | "vertex";
  remainingToday?: number;
}

/** Prüft anhand der ersten Bytes, ob die Datei wirklich das angegebene Bildformat hat. */
export function matchesImageType(bytes: Buffer, mimeType: string): boolean {
  switch (mimeType) {
    case "image/jpeg":
      return bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
    case "image/png":
      return bytes.subarray(0, 4).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47]));
    case "image/webp":
      return bytes.subarray(0, 4).toString("ascii") === "RIFF" && bytes.subarray(8, 12).toString("ascii") === "WEBP";
    default:
      return false;
  }
}
