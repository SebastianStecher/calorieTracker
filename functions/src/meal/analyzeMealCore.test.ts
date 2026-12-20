import { HttpsError } from "firebase-functions/v2/https";
import { describe, expect, it } from "vitest";

import { DemoAnalyzer, MealAnalyzer } from "./analyzer.js";
import { analyzeMealCore as core, CoreDeps } from "./analyzeMealCore.js";
import { dailyLimitReached, DAILY_LIMIT, todayInVienna, UsageCounter } from "./usageLimit.js";
import { MAX_IMAGE_BYTES } from "./schemas.js";

/** Zähler im Speicher statt in Firestore, für schnelle Tests. */
class MemoryUsage implements UsageCounter {
  count = 0;
  async reserve() {
    if (this.count >= DAILY_LIMIT) throw dailyLimitReached();
    this.count++;
    return { date: "2026-12-18", remaining: DAILY_LIMIT - this.count };
  }
  async release() {
    this.count--;
  }
}
const analyzeMealCore = (d: Omit<CoreDeps, "usage"> & { usage?: UsageCounter }, raw: unknown) =>
  core({ usage: new MemoryUsage(), ...d }, "uid-1", raw);

const IMAGE = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(100)]).toString("base64");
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
  it("Grenzwert: Bild mit genau 2 MB wird angenommen, 1 Byte mehr abgelehnt (Fehler B-3)", async () => {
    // Gleiche Grenze wie in der App (image_check.dart): bytes.length > 2 MB ist zu groß.
    const jpeg = (size: number) =>
      Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(size - 4)]).toString("base64");
    await expect(analyzeMealCore(deps, { imageBase64: jpeg(MAX_IMAGE_BYTES), mimeType: "image/jpeg" })).resolves.toBeTruthy();
    await expect(
      analyzeMealCore(deps, { imageBase64: jpeg(MAX_IMAGE_BYTES + 1), mimeType: "image/jpeg" }),
    ).rejects.toMatchObject({ code: "invalid-argument" });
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
    // Mit passendem Nutzertext bleibt fromUserText erhalten (siehe Iteration 5).
    const r = await analyzeMealCore({ analyzer: analyzerReturning({ positions: [valid] }) }, { ...input, text: "150 g Reis" });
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

describe("Tageslimit (NFR-03)", () => {
  const input = { imageBase64: IMAGE, mimeType: "image/jpeg" };
  it("31. Anfrage wird abgelehnt", async () => {
    const usage = new MemoryUsage();
    for (let i = 0; i < DAILY_LIMIT; i++) await analyzeMealCore({ analyzer: new DemoAnalyzer(), usage }, input);
    await expect(analyzeMealCore({ analyzer: new DemoAnalyzer(), usage }, input)).rejects.toMatchObject({
      code: "resource-exhausted",
    });
  });
  it("liefert verbleibende Anfragen zurück", async () => {
    const r = await analyzeMealCore({ analyzer: new DemoAnalyzer() }, input);
    expect(r.remainingToday).toBe(DAILY_LIMIT - 1);
  });
  it("ungültige Eingabe verbraucht kein Kontingent", async () => {
    const usage = new MemoryUsage();
    await expect(analyzeMealCore({ analyzer: new DemoAnalyzer(), usage }, { mimeType: "image/jpeg" })).rejects.toBeTruthy();
    expect(usage.count).toBe(0);
  });
  it("Versuch ohne Ergebnis zählt", async () => {
    const usage = new MemoryUsage();
    await expect(analyzeMealCore({ analyzer: analyzerReturning({ positions: [] }), usage }, input)).rejects.toBeTruthy();
    expect(usage.count).toBe(1);
  });
  it("KI nicht erreichbar: Versuch wird zurückgegeben, Fehler unavailable", async () => {
    const usage = new MemoryUsage();
    const broken: MealAnalyzer = { mode: "vertex", analyze: async () => { throw new Error("ECONNRESET"); } };
    // (Netzwerkfehler ohne HTTP-Status gilt als vorübergehend)
    await expect(analyzeMealCore({ analyzer: broken, usage }, input)).rejects.toMatchObject({ code: "unavailable" });
    expect(usage.count).toBe(0);
  });
  it("todayInVienna: 23:30 UTC im Winter ist in Wien schon der nächste Tag", () => {
    expect(todayInVienna(new Date("2026-12-17T23:30:00Z"))).toBe("2026-12-18");
    expect(todayInVienna(new Date("2026-12-17T22:30:00Z"))).toBe("2026-12-17");
  });
});

describe("Härtung nach Review (Iteration 5)", () => {
  const input = { imageBase64: IMAGE, mimeType: "image/jpeg" };
  const valid = { name: "Reis", grams: 150, kcalPer100g: 130, proteinPer100g: 2.7, carbsPer100g: 28, fatPer100g: 0.3, fromUserText: true };
  it("lehnt Data-URLs und Nicht-Base64 ab", async () => {
    await expect(analyzeMealCore(deps, { imageBase64: "data:image/jpeg;base64," + IMAGE, mimeType: "image/jpeg" })).rejects.toMatchObject({ code: "invalid-argument" });
    await expect(analyzeMealCore(deps, { imageBase64: "kein base64!", mimeType: "image/jpeg" })).rejects.toMatchObject({ code: "invalid-argument" });
  });
  it("lehnt Dateien ab, die nicht zum angegebenen Bildformat passen", async () => {
    const pdf = Buffer.from("%PDF-1.7 ....").toString("base64");
    await expect(analyzeMealCore(deps, { imageBase64: pdf, mimeType: "image/jpeg" })).rejects.toMatchObject({ code: "invalid-argument" });
  });
  it("fromUserText nur, wenn die Grammzahl im Text steht (FR-05)", async () => {
    const r = await analyzeMealCore({ analyzer: analyzerReturning({ positions: [valid] }) }, { ...input, text: "Reis, gewogen 200 g" });
    expect(r.positions[0].fromUserText).toBe(false);
    const ok = await analyzeMealCore({ analyzer: analyzerReturning({ positions: [valid] }) }, { ...input, text: "150 g Reis" });
    expect(ok.positions[0].fromUserText).toBe(true);
  });
  it("Makros über 100 g pro 100 g werden abgelehnt", async () => {
    await expect(
      analyzeMealCore({ analyzer: analyzerReturning({ positions: [{ ...valid, proteinPer100g: 60, carbsPer100g: 60 }] }) }, input),
    ).rejects.toMatchObject({ code: "not-found" });
  });
  it("Zeitlimit (deadline-exceeded) gibt den Versuch nicht zurück", async () => {
    const usage = new MemoryUsage();
    const slow: MealAnalyzer = { mode: "vertex", analyze: async () => { throw new HttpsError("deadline-exceeded", "zu langsam"); } };
    await expect(analyzeMealCore({ analyzer: slow, usage }, input)).rejects.toMatchObject({ code: "deadline-exceeded" });
    expect(usage.count).toBe(1);
  });
  it("Konfigurationsfehler (403) -> internal, Versuch zählt", async () => {
    const usage = new MemoryUsage();
    const forbidden: MealAnalyzer = { mode: "vertex", analyze: async () => { throw Object.assign(new Error("API not enabled"), { status: 403 }); } };
    await expect(analyzeMealCore({ analyzer: forbidden, usage }, input)).rejects.toMatchObject({ code: "internal" });
    expect(usage.count).toBe(1);
  });
  it("Fehler beim Zurückgeben des Versuchs verdeckt den eigentlichen Fehler nicht", async () => {
    const usage = new MemoryUsage();
    usage.release = async () => { throw new Error("Firestore weg"); };
    const broken: MealAnalyzer = { mode: "vertex", analyze: async () => { throw Object.assign(new Error("503"), { status: 503 }); } };
    await expect(analyzeMealCore({ analyzer: broken, usage }, input)).rejects.toMatchObject({ code: "unavailable" });
  });
});
