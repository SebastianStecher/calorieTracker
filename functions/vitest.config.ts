import { defineConfig } from "vitest/config";

// Unit-Tests: liegen neben dem Code (src/**/*.test.ts), laufen ohne Emulatoren.
export default defineConfig({
  test: {
    include: ["src/**/*.test.ts"],
    coverage: {
      provider: "v8",
      include: ["src/**/*.ts"],
      exclude: ["src/**/*.test.ts"],
      reporter: ["text", "json-summary", "html"],
    },
  },
});
