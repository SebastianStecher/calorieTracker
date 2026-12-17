/**
 * Einstiegspunkt der Cloud Functions.
 *
 * Laut Architektur (docs/architecture.md, Abschnitt 3.2) gibt es genau zwei Functions:
 *   - analyzeMeal   → folgt in Schritt 4 (US-03, US-04)
 *   - deleteAccount → folgt in Schritt 5 (US-22)
 */
import { setGlobalOptions } from "firebase-functions/v2";
import { initializeApp } from "firebase-admin/app";

// Alle Functions laufen in Frankfurt (NFR-01). Ohne diese Zeile wäre der Standard us-central1.
// maxInstances begrenzt, wie viele Instanzen parallel starten dürfen (Kostenbremse, NFR-03).
setGlobalOptions({ region: "europe-west3", maxInstances: 5 });

initializeApp();

export { analyzeMeal } from "./analyzeMeal.js";
