import { defineConfig } from "vitest/config";

// Integrationstests: brauchen die Firebase-Emulatoren (npm run test:integration).
export default defineConfig({
  test: {
    include: ["test/integration/**/*.int.test.ts"],
    // Nacheinander, weil sich die Tests den globalen KI-Zähler teilen.
    fileParallelism: false,
    testTimeout: 30_000,
    hookTimeout: 30_000,
  },
});
