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
  imageBase64: z.string().min(1, "Bild fehlt"),
  mimeType: z.enum(["image/jpeg", "image/png", "image/webp"]),
  text: z.string().max(MAX_TEXT_LENGTH).optional(),
});
export type AnalyzeMealInput = z.infer<typeof AnalyzeMealInput>;

/** Eine erkannte Position mit Nährwerten pro 100 g (FR-04). */
export const AnalyzedPosition = z.object({
  name: z.string().min(1).max(80),
  grams: z.number().int().min(1).max(5000),
  kcalPer100g: z.number().min(0).max(900),
  proteinPer100g: z.number().min(0).max(100),
  carbsPer100g: z.number().min(0).max(100),
  fatPer100g: z.number().min(0).max(100),
  fromUserText: z.boolean(),
});
export type AnalyzedPosition = z.infer<typeof AnalyzedPosition>;

export interface AnalyzeMealResult {
  positions: AnalyzedPosition[];
  /** "demo" = feste Beispielwerte, "vertex" = echte KI. Die App zeigt das an. */
  mode: "demo" | "vertex";
  remainingToday?: number;
}
