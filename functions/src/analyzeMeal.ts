/**
 * Cloud Function analyzeMeal (US-03, US-04; architecture.md 6.2).
 *
 * Callable Function: Die App ruft sie über das Firebase SDK auf, das das
 * Login-Token mitschickt. Das Foto kommt direkt im Aufruf mit und wird
 * nirgends gespeichert (NFR-01).
 */
import { onCall, HttpsError } from "firebase-functions/v2/https";

import { DemoAnalyzer, MealAnalyzer } from "./meal/analyzer.js";
import { analyzeMealCore } from "./meal/analyzeMealCore.js";

function createAnalyzer(): MealAnalyzer {
  // AI_MODE kommt aus functions/.env (Vorlage: .env.example).
  return new DemoAnalyzer();
}

export const analyzeMeal = onCall({ timeoutSeconds: 60, memory: "512MiB" }, async (request) => {
  // NFR-02: nur mit Anmeldung (HTTP 401 / unauthenticated)
  if (!request.auth) throw new HttpsError("unauthenticated", "Bitte anmelden.");
  return analyzeMealCore({ analyzer: createAnalyzer() }, request.data);
});
