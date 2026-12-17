/**
 * Echte KI-Analyse mit Gemini über Vertex AI (ADR-002).
 *
 * - Region europe-west3 (Frankfurt): Verarbeitung in der EU (NFR-01)
 * - Kein API-Schlüssel: Authentifizierung über das Dienstkonto des
 *   Google-Projekts (NFR-02)
 * - Antwortformat per JSON-Schema vorgegeben; geprüft wird trotzdem in
 *   analyzeMealCore (FR-04)
 */
import { GoogleGenAI } from "@google/genai";
import { HttpsError } from "firebase-functions/v2/https";
import { z } from "zod";

import { MealAnalyzer } from "./analyzer.js";
import { buildUserPrompt, SYSTEM_INSTRUCTION } from "./prompt.js";
import { AnalysisResponse } from "./schemas.js";

/** Teil des SDK, den wir nutzen; in Tests durch eine Attrappe ersetzbar. */
export interface GenerateContentClient {
  models: {
    generateContent(params: Parameters<GoogleGenAI["models"]["generateContent"]>[0]): Promise<{ text?: string }>;
  };
}

export interface VertexOptions {
  project: string;
  location: string;
  model: string;
  /**
   * Interne Grenze für den KI-Aufruf. Die App bricht nach 30 s ab (US-03 AK3);
   * mit Kaltstart, Zähler und Upload muss die Antwort davor fertig sein.
   */
  timeoutMs?: number;
  client?: GenerateContentClient;
}

/**
 * JSON-Schema für Gemini, aus demselben zod-Schema wie die Prüfung erzeugt.
 * Der Metadaten-Schlüssel "$schema" wird entfernt, weil Vertex AI nur eine
 * Teilmenge von JSON Schema unterstützt.
 */
const { $schema: _unused, ...schemaWithoutMeta } = z.toJSONSchema(AnalysisResponse, { io: "input" });
export const RESPONSE_JSON_SCHEMA = schemaWithoutMeta;

export class VertexAnalyzer implements MealAnalyzer {
  readonly mode = "vertex" as const;
  private readonly client: GenerateContentClient;

  constructor(private readonly options: VertexOptions) {
    this.client = options.client ?? new GoogleGenAI({ vertexai: true, project: options.project, location: options.location });
  }

  async analyze(imageBase64: string, mimeType: string, text: string | undefined): Promise<unknown> {
    const abort = new AbortController();
    const timer = setTimeout(() => abort.abort(), this.options.timeoutMs ?? 20_000);
    try {
      const response = await this.client.models.generateContent({
        model: this.options.model,
        contents: [{ role: "user", parts: [{ text: buildUserPrompt(text) }, { inlineData: { mimeType, data: imageBase64 } }] }],
        config: {
          systemInstruction: SYSTEM_INSTRUCTION,
          responseMimeType: "application/json",
          responseJsonSchema: RESPONSE_JSON_SCHEMA,
          temperature: 0, // möglichst gleiche Antwort auf gleiche Eingabe (Testserie FR-05)
          thinkingConfig: { thinkingBudget: 0 }, // keine "Denk"-Tokens: schneller und günstiger
          abortSignal: abort.signal,
        },
      });
      return parseJson(response.text);
    } catch (error) {
      if (abort.signal.aborted) throw new HttpsError("deadline-exceeded", "Analyse dauert zu lange.");
      throw error; // analyzeMealCore macht daraus "unavailable" und gibt den Versuch zurück
    } finally {
      clearTimeout(timer);
    }
  }
}

/** Ungültiges JSON wird als Text durchgereicht; die Schema-Prüfung lehnt es dann ab. */
function parseJson(text: string | undefined): unknown {
  try {
    return JSON.parse(text ?? "");
  } catch {
    return text;
  }
}
