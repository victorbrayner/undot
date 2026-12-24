import { cloudflareTest, readD1Migrations } from "@cloudflare/vitest-plugin";
import { defineConfig } from "vitest/config";

export default defineConfig({
  plugins: [
    cloudflareTest(async () => ({
      wrangler: { configPath: "./wrangler.jsonc" },
      miniflare: {
        bindings: {
          TEST_MIGRATIONS: await readD1Migrations("migrations"),
          SEASONS: "0.2,0.3",
          RUN_KEY: "test-key",
          // Made-up values, on purpose unlike the real ones.
          LIMITS: JSON.stringify({
            maxSeconds: 1000, maxKillsPerSecond: 2, maxPointsPerKill: 100,
            startPoints: 100, maxPointsPerSecond: 50,
          }),
        },
      },
    })),
  ],
  test: { setupFiles: ["./test/setup.ts"] },
});
