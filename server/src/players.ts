import { randomToken, sha256 } from "./crypto";
import { ApiError, type Env } from "./env";

/** Capitals only, like the game's font. */
const NAME = /^[A-Z0-9][A-Z0-9 _-]{1,10}[A-Z0-9]$/;

export interface Player {
  id: string;
  name: string;
  hidden: number;
}

export function readName(value: unknown): string {
  const name = typeof value === "string" ? value.trim().replace(/\s+/g, " ").toUpperCase() : "";
  if (!NAME.test(name)) throw new ApiError(400, "bad_name");
  return name;
}

/** The device keeps "id.secret". Only a hash of the secret is stored here. */
export async function createPlayer(env: Env, name: string) {
  const id = randomToken(9);
  const secret = randomToken(32);
  await env.DB.prepare("INSERT INTO players (id, secret_hash, name, created_at) VALUES (?, ?, ?, ?)")
    .bind(id, await sha256(secret), name, Date.now()).run();
  return { id, name, key: `${id}.${secret}` };
}

/** The player behind the request, or null when it carries no key. */
export async function findPlayer(request: Request, env: Env): Promise<Player | null> {
  const header = request.headers.get("Authorization");
  if (header === null) return null;
  const [, id, secret] = /^Bearer ([\w-]+)\.([\w-]+)$/.exec(header) ?? [];
  const player = id && secret
    ? await env.DB.prepare("SELECT id, name, hidden FROM players WHERE id = ? AND secret_hash = ?")
      .bind(id, await sha256(secret)).first<Player>()
    : null;
  if (!player) throw new ApiError(401, "unknown_player");
  return player;
}

export async function requirePlayer(request: Request, env: Env): Promise<Player> {
  const player = await findPlayer(request, env);
  if (!player) throw new ApiError(401, "unknown_player");
  return player;
}
