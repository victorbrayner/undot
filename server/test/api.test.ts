import { env, exports } from "cloudflare:workers";
import { describe, expect, it } from "vitest";
import { parseLimits } from "../src/limits";
import { issueRun, TOKEN_LIFETIME } from "../src/runs";

let address = 0;

/** Each call comes from a new address unless told otherwise, so rate limits stay out of the way. */
async function call(method: string, path: string, body?: unknown, key?: string, ip = `10.0.0.${address++}`) {
  const headers: Record<string, string> = { "CF-Connecting-IP": ip };
  if (key) headers.Authorization = `Bearer ${key}`;
  const response = await exports.default.fetch(new Request(`https://api.test${path}`, {
    method, headers, body: body === undefined ? undefined : JSON.stringify(body),
  }));
  return { status: response.status, body: await response.json<any>() };
}

async function join(name: string): Promise<string> {
  return (await call("POST", "/v1/players", { name })).body.key;
}

/** A token handed out a while ago, as if the run had been played since then. */
const oldRun = (secondsAgo = 600, season = "0.2") => issueRun(season, env.RUN_KEY, Date.now() - secondsAgo * 1000);

async function submit(key: string, score: number, more: object = {}) {
  return call("POST", "/v1/scores",
    { run: await oldRun(), score, seconds: 100, kills: 100, input: "touch", ...more }, key);
}

describe("players", () => {
  it("cleans up names and refuses what the game cannot draw", async () => {
    expect((await call("POST", "/v1/players", { name: "  dot   1 " })).body.name).toBe("DOT 1");
    for (const name of ["AB", "ABCDEFGHIJKLM", "<B>HI", "ÇÃO", "", 7, undefined]) {
      expect(await call("POST", "/v1/players", { name })).toEqual({ status: 400, body: { error: "bad_name" } });
    }
  });

  it("stores no usable secret", async () => {
    const key = await join("ANA");
    const row = await env.DB.prepare("SELECT * FROM players").first();
    expect(JSON.stringify(row)).not.toContain(key.split(".")[1]);
  });

  it("can be renamed only by their own device", async () => {
    const key = await join("ANA");
    await submit(key, 500);
    expect((await call("PATCH", "/v1/players/me", { name: "BIA" }, `${key}x`)).status).toBe(401);
    expect((await call("PATCH", "/v1/players/me", { name: "BIA" })).status).toBe(401);
    await call("PATCH", "/v1/players/me", { name: "BIA" }, key);
    expect((await call("GET", "/v1/seasons/0.2")).body.top[0].name).toBe("BIA");
  });

  it("can erase everything about themselves", async () => {
    const key = await join("ANA");
    await submit(key, 500);
    expect((await call("DELETE", "/v1/players/me", undefined, key)).status).toBe(200);
    for (const table of ["players", "runs", "bests"]) {
      expect((await env.DB.prepare(`SELECT COUNT(*) AS n FROM ${table}`).first<any>()).n).toBe(0);
    }
  });
});

describe("board", () => {
  it("ranks players and tells who to beat next", async () => {
    const [ana, bia, caio] = [await join("ANA"), await join("BIA"), await join("CAIO")];
    await submit(ana, 900, { input: "mouse" });
    await submit(bia, 700);
    const { body } = await submit(caio, 500, { input: "gamepad" });
    expect(body.me).toEqual({ rank: 3, name: "CAIO", score: 500, seconds: 100, input: "gamepad" });
    expect(body.above).toMatchObject({ rank: 2, name: "BIA", score: 700 });

    const board = (await call("GET", "/v1/seasons/0.2", undefined, ana)).body;
    expect(board.top.map((row: any) => row.name)).toEqual(["ANA", "BIA", "CAIO"]);
    expect(board).toMatchObject({ me: { rank: 1, input: "mouse" }, above: null });
  });

  it("keeps only the best score of each player", async () => {
    const key = await join("ANA");
    await submit(key, 500);
    expect((await submit(key, 300)).body.me.score).toBe(500);
    expect((await submit(key, 800)).body.me.score).toBe(800);
    expect((await call("GET", "/v1/seasons/0.2")).body.top).toHaveLength(1);
  });

  it("gives a tie to whoever got there first", async () => {
    const [ana, bia] = [await join("ANA"), await join("BIA")];
    await submit(ana, 500);
    await new Promise((done) => setTimeout(done, 5));
    const { body } = await submit(bia, 500);
    expect(body).toMatchObject({ me: { rank: 2 }, above: { name: "ANA" } });
  });

  it("shows ten players, and the standing of those below", async () => {
    let last;
    for (let i = 0; i < 12; i++) last = await submit(await join(`DOT ${i}`), 1000 - i);
    expect(last!.body.me.rank).toBe(12);
    expect((await call("GET", "/v1/seasons/0.2")).body.top).toHaveLength(10);
  });

  it("keeps seasons apart, and old ones readable", async () => {
    const key = await join("ANA");
    await submit(key, 500, { run: await oldRun(600, "0.3") });
    expect((await call("GET", "/v1/seasons/0.2")).body.top).toEqual([]);
    expect((await call("GET", "/v1/seasons/0.3")).body.top).toHaveLength(1);
    expect((await call("GET", "/v1/seasons/0.1")).status).toBe(200);
    expect((await submit(key, 500, { run: await oldRun(600, "0.1") })).body.error).toBe("closed_season");
    expect((await call("POST", "/v1/runs", { season: "0.1" })).body.error).toBe("closed_season");
  });

  it("leaves hidden players out, without telling them why", async () => {
    const [ana, bia] = [await join("ANA"), await join("BIA")];
    await submit(ana, 900);
    await submit(bia, 500);
    await env.DB.prepare("UPDATE players SET hidden = 1 WHERE name = 'ANA'").run();
    expect((await call("GET", "/v1/seasons/0.2", undefined, bia)).body).toMatchObject({
      top: [{ rank: 1, name: "BIA" }], me: { rank: 1 }, above: null,
    });
    expect((await call("GET", "/v1/seasons/0.2", undefined, ana)).body.me.rank).toBe(1);
  });
});

describe("runs", () => {
  it("takes a short run with a token just handed out", async () => {
    const key = await join("ANA");
    const { run } = (await call("POST", "/v1/runs", { season: "0.2" })).body;
    expect((await submit(key, 50, { run, seconds: 2, kills: 2 })).status).toBe(200);
  });

  it("answers a retry the same way, but counts a token once", async () => {
    const [ana, bia] = [await join("ANA"), await join("BIA")];
    const run = await oldRun();
    const first = await submit(ana, 500, { run });
    expect(await submit(ana, 500, { run })).toEqual(first);
    expect((await submit(ana, 900, { run })).status).toBe(403);
    expect((await submit(bia, 500, { run })).status).toBe(403);
    expect((await env.DB.prepare("SELECT COUNT(*) AS n FROM runs").first<any>()).n).toBe(1);
  });

  it("refuses forged and expired tokens", async () => {
    const key = await join("ANA");
    const run = await oldRun();
    for (const forged of ["", "x", run.replace("0.2", "0.3"), `${run}x`, await issueRun("0.2", "other key", 0)]) {
      expect((await submit(key, 500, { run: forged })).status).toBe(403);
    }
    expect((await submit(key, 500, { run: await oldRun(TOKEN_LIFETIME / 1000 + 60) })).body.error).toBe("run_expired");
  });

  it("refuses impossible results with one same answer", async () => {
    const key = await join("ANA");
    for (const result of [
      { score: 500, seconds: 700, kills: 100 }, // longer than the token exists
      { score: 500, seconds: 1100, kills: 100, run: await oldRun(2000) }, // too long
      { score: 500, seconds: 100, kills: 900 }, // too many kills
      { score: 500, seconds: 100, kills: 4 }, // too much for so few kills
      { score: 9000, seconds: 100, kills: 200 }, // too much for so little time
    ]) {
      const { score, ...more } = result;
      expect(await submit(key, score, more)).toEqual({ status: 403, body: { error: "run_rejected" } });
    }
  });

  it("refuses malformed bodies", async () => {
    const key = await join("ANA");
    for (const more of [{ score: -1 }, { score: 1.5 }, { score: "9" }, { kills: null }, { input: "bot" }, { run: 3 }]) {
      expect((await submit(key, 500, more)).status).toBe(400);
    }
    expect((await call("POST", "/v1/scores", "x".repeat(5000), key)).status).toBe(413);
  });

  it("needs a player", async () => {
    expect((await call("POST", "/v1/scores", { run: await oldRun() })).status).toBe(401);
  });
});

describe("server", () => {
  it("does not run without every limit", () => {
    expect(() => parseLimits("{}")).toThrow();
    expect(() => parseLimits(env.LIMITS.replace("maxKillsPerSecond", "typo"))).toThrow(/maxKillsPerSecond/);
  });

  it("slows down who creates many players", async () => {
    const statuses = [];
    for (let i = 0; i < 7; i++) statuses.push((await call("POST", "/v1/players", { name: "ANA" }, undefined, "10.9.9.9")).status);
    expect(statuses).toContain(429);
  });

  it("answers the game's site and local builds", async () => {
    for (const [origin, allowed] of [
      ["https://victorbrayner.github.io", "https://victorbrayner.github.io"],
      ["http://localhost:8060", "http://localhost:8060"],
      ["https://evil.example", "https://victorbrayner.github.io"],
    ] as const) {
      const response = await exports.default.fetch(
        new Request("https://api.test/v1/scores", { method: "OPTIONS", headers: { Origin: origin } }));
      expect(response.headers.get("Access-Control-Allow-Origin")).toBe(allowed);
    }
    expect((await call("GET", "/nothing")).status).toBe(404);
  });
});
