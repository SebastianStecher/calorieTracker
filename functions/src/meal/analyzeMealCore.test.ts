import { describe, expect, it } from "vitest";

import { DemoAnalyzer, MealAnalyzer } from "./analyzer.js";
import { analyzeMealCore } from "./analyzeMealCore.js";

const IMAGE = Buffer.from("fake-jpeg").toString("base64");
const deps = { analyzer: new DemoAnalyzer() };

const analyzerReturning = (raw: unknown): MealAnalyzer => ({ mode: "vertex", analyze: async () => raw });

describe("analyzeMealCore – Eingabeprüfung", () => {
  it("lehnt fehlendes Bild ab", async () => {
    await expect(analyzeMealCore(deps, { mimeType: "image/jpeg" })).rejects.toMatchObject({ code: "invalid-argument" });
  });
  it("lehnt Freitext über 500 Zeichen ab (US-04 AK1)", async () => {
    await expect(
      analyzeMealCore(deps, { imageBase64: IMAGE, mimeType: "image/jpeg", text: "x".repeat(501) }),
    ).rejects.toMatchObject({ code: "invalid-argument" });
  });
  it("lehnt Bilder über 2 MB ab", async () => {
    const big = "A".repeat(3 * 1024 * 1024);
    await expect(analyzeMealCore(deps, { imageBase64: big, mimeType: "image/jpeg" })).rejects.toMatchObject({
      code: "invalid-argument",
    });
  });
  it("lehnt unbekannte Bildformate ab", async () => {
    await expect(analyzeMealCore(deps, { imageBase64: IMAGE, mimeType: "image/gif" })).rejects.toMatchObject({
      code: "invalid-argument",
    });
  });
});

describe("Demo-Modus", () => {
  it("übernimmt Grammangaben aus dem Text exakt (US-04 AK2)", async () => {
    const r = await analyzeMealCore(deps, { imageBase64: IMAGE, mimeType: "image/jpeg", text: "150 g Reis gewogen" });
    const reis = r.positions.find((p) => p.name.startsWith("Reis"))!;
    expect(reis.grams).toBe(150);
    expect(reis.fromUserText).toBe(true);
    expect(r.mode).toBe("demo");
  });
  it("ergänzt im Text genannte Lebensmittel, EL als Schätzung (US-04 AK3)", async () => {
    const r = await analyzeMealCore(deps, { imageBase64: IMAGE, mimeType: "image/jpeg", text: "+ 1 EL Olivenöl" });
    const oel = r.positions.find((p) => p.name === "Olivenöl")!;
    expect(oel.grams).toBeGreaterThanOrEqual(5);
    expect(oel.grams).toBeLessThanOrEqual(20);
    expect(oel.fromUserText).toBe(false);
  });
});

describe("Ergebnis", () => {
  it("leere Liste ergibt NO_FOOD_DETECTED (US-03 AK3)", async () => {
    await expect(
      analyzeMealCore({ analyzer: analyzerReturning({ positions: [] }) }, { imageBase64: IMAGE, mimeType: "image/jpeg" }),
    ).rejects.toMatchObject({ code: "not-found", details: { reason: "NO_FOOD_DETECTED" } });
  });
});

describe("Prüfung der KI-Antwort (FR-04)", () => {
  const input = { imageBase64: IMAGE, mimeType: "image/jpeg" };
  const valid = { name: "Reis", grams: 150, kcalPer100g: 130, proteinPer100g: 2.7, carbsPer100g: 28, fatPer100g: 0.3, fromUserText: true };
  const rejects = async (raw: unknown) =>
    expect(analyzeMealCore({ analyzer: analyzerReturning(raw) }, input)).rejects.toMatchObject({
      code: "not-found",
      details: { reason: "NO_FOOD_DETECTED" },
    });

  it("gültige Antwort wird durchgereicht", async () => {
    const r = await analyzeMealCore({ analyzer: analyzerReturning({ positions: [valid] }) }, input);
    expect(r.positions).toEqual([valid]);
    expect(r.mode).toBe("vertex");
  });
  it("rundet Gramm wie 150.0 oder 149.6 statt die Antwort zu verwerfen", async () => {
    const r = await analyzeMealCore({ analyzer: analyzerReturning({ positions: [{ ...valid, grams: 149.6 }] }) }, input);
    expect(r.positions[0].grams).toBe(150);
  });
  it("kein Objekt / Text / null", async () => {
    await rejects("Hier ist deine Mahlzeit: Reis");
    await rejects(null);
    await rejects([valid]);
  });
  it("fehlende Felder", async () => {
    const { kcalPer100g: _omit, ...missing } = valid;
    await rejects({ positions: [missing] });
  });
  it("falsche Typen", async () => {
    await rejects({ positions: [{ ...valid, grams: "150 g" }] });
    await rejects({ positions: [{ ...valid, fromUserText: "ja" }] });
  });
  it("unplausible Werte", async () => {
    await rejects({ positions: [{ ...valid, kcalPer100g: 1200 }] });
    await rejects({ positions: [{ ...valid, grams: 0 }] });
    await rejects({ positions: [{ ...valid, proteinPer100g: -1 }] });
  });
  it("mehr als 20 Positionen", async () => {
    await rejects({ positions: Array(21).fill(valid) });
  });
});
