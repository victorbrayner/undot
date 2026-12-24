import { standing, topRows } from "./board";
import { ApiError, type Env } from "./env";
import { checkResult, parseLimits } from "./limits";
import { createPlayer, findPlayer, readName, requirePlayer } from "./players";
import { issueRun, readRun } from "./runs";

const SITE = "https://victorbrayner.github.io";
const LOCAL = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;
const MAX_BODY = 2048;
const TOP_SIZE = 10;
const INPUTS = ["touch", "gamepad", "mouse"];

export default {
  async fetch(request, env): Promise<Response> {
    const headers = corsHeaders(request);
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
    try {
      return Response.json(await route(request, env), { headers });
    } catch (error) {
      if (error instanceof ApiError) {
        return Response.json({ error: error.code }, { status: error.status, headers });
      }
      console.error(error);
      return Response.json({ error: "internal" }, { status: 500, headers });
    }
  },
} satisfies ExportedHandler<Env>;

async function route(request: Request, env: Env): Promise<unknown> {
  const path = new URL(request.url).pathname;
  const board = /^\/v1\/seasons\/(\d+\.\d+)$/.exec(path);
  if (request.method === "GET" && board) return showBoard(request, env, board[1]!);
  switch (`${request.method} ${path}`) {
    case "POST /v1/runs": return startRun(request, env);
    case "POST /v1/scores": return submitScore(request, env);
    case "POST /v1/players": return signUp(request, env);
    case "PATCH /v1/players/me": return rename(request, env);
    case "DELETE /v1/players/me": return forget(request, env);
  }
  throw new ApiError(404, "not_found");
}

/** The best players of a season. With a key, also the player's own standing. */
async function showBoard(request: Request, env: Env, season: string) {
  const player = await findPlayer(request, env);
  const top = await topRows(env, season, TOP_SIZE);
  return { season, top, ...(player ? await standing(env, season, player) : { me: null, above: null }) };
}

async function startRun(request: Request, env: Env) {
  await limitRate(env.WRITES, request);
  const { season } = await readBody(request);
  if (typeof season !== "string" || !env.SEASONS.split(",").includes(season)) {
    throw new ApiError(400, "closed_season");
  }
  return { run: await issueRun(season, env.RUN_KEY, Date.now()) };
}

async function submitScore(request: Request, env: Env) {
  await limitRate(env.WRITES, request);
  const limits = parseLimits(env.LIMITS);
  const player = await requirePlayer(request, env);
  const body = await readBody(request);
  const now = Date.now();
  if (typeof body.run !== "string") throw new ApiError(400, "bad_request");
  const run = await readRun(body.run, env.RUN_KEY, now);
  if (!env.SEASONS.split(",").includes(run.season)) throw new ApiError(400, "closed_season");
  const input = body.input;
  if (typeof input !== "string" || !INPUTS.includes(input)) throw new ApiError(400, "bad_request");
  const result = { score: readCount(body.score), seconds: readCount(body.seconds), kills: readCount(body.kills) };

  const known = await env.DB.prepare("SELECT player_id, score FROM runs WHERE id = ?")
    .bind(run.id).first<{ player_id: string; score: number }>();
  if (known) {
    // The game retries when the first answer got lost: same run, same answer.
    if (known.player_id !== player.id || known.score !== result.score) throw new ApiError(403, "run_rejected");
  } else {
    checkResult(result, now - run.startedAt, limits);
    await env.DB.batch([
      env.DB.prepare(`INSERT INTO runs (id, player_id, season, score, seconds, kills, input, submitted_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)`)
        .bind(run.id, player.id, run.season, result.score, result.seconds, result.kills, input, now),
      env.DB.prepare(`INSERT INTO bests (season, player_id, score, seconds, input, achieved_at)
        VALUES (?, ?, ?, ?, ?, ?)
        ON CONFLICT DO UPDATE SET score = excluded.score, seconds = excluded.seconds,
          input = excluded.input, achieved_at = excluded.achieved_at
        WHERE excluded.score > bests.score`)
        .bind(run.season, player.id, result.score, result.seconds, input, now),
    ]);
  }
  return { season: run.season, ...await standing(env, run.season, player) };
}

async function signUp(request: Request, env: Env) {
  await limitRate(env.SIGNUPS, request);
  return createPlayer(env, readName((await readBody(request)).name));
}

async function rename(request: Request, env: Env) {
  await limitRate(env.WRITES, request);
  const player = await requirePlayer(request, env);
  const name = readName((await readBody(request)).name);
  await env.DB.prepare("UPDATE players SET name = ? WHERE id = ?").bind(name, player.id).run();
  return { id: player.id, name };
}

/** Erases the player and everything they sent. */
async function forget(request: Request, env: Env) {
  await limitRate(env.WRITES, request);
  const player = await requirePlayer(request, env);
  await env.DB.batch(["DELETE FROM bests WHERE player_id = ?", "DELETE FROM runs WHERE player_id = ?",
    "DELETE FROM players WHERE id = ?"].map((sql) => env.DB.prepare(sql).bind(player.id)));
  return {};
}

/** By address, which is only used here and never stored. */
async function limitRate(limiter: RateLimit, request: Request): Promise<void> {
  const { success } = await limiter.limit({ key: request.headers.get("CF-Connecting-IP") ?? "unknown" });
  if (!success) throw new ApiError(429, "slow_down");
}

async function readBody(request: Request): Promise<Record<string, unknown>> {
  const text = await request.text();
  if (text.length > MAX_BODY) throw new ApiError(413, "too_large");
  try {
    const body: unknown = JSON.parse(text);
    if (typeof body === "object" && body !== null) return body as Record<string, unknown>;
  } catch {
    // Falls through to the same answer as any other malformed body.
  }
  throw new ApiError(400, "bad_request");
}

/** Whole numbers only. Godot may write 12 as 12.0, which JSON reads as the same number. */
function readCount(value: unknown): number {
  if (!Number.isSafeInteger(value) || (value as number) < 0) throw new ApiError(400, "bad_request");
  return value as number;
}

function corsHeaders(request: Request): Record<string, string> {
  const origin = request.headers.get("Origin") ?? "";
  return {
    "Access-Control-Allow-Origin": LOCAL.test(origin) ? origin : SITE,
    "Access-Control-Allow-Methods": "GET, POST, PATCH, DELETE",
    "Access-Control-Allow-Headers": "Authorization, Content-Type",
    "Access-Control-Max-Age": "86400",
    "Cache-Control": "no-store",
    Vary: "Origin",
  };
}
