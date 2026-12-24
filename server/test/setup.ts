import { applyD1Migrations, reset, type D1Migration } from "cloudflare:test";
import { env } from "cloudflare:workers";
import { beforeEach } from "vitest";
import type { Env as ServerEnv } from "../src/env";

declare global {
  namespace Cloudflare {
    interface Env extends ServerEnv { TEST_MIGRATIONS: D1Migration[] }
    interface GlobalProps { mainModule: typeof import("../src/index") }
  }
}

beforeEach(async () => {
  await reset();
  await applyD1Migrations(env.DB, env.TEST_MIGRATIONS);
});
