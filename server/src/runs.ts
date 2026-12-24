import { randomToken, sameText, sign } from "./crypto";
import { ApiError } from "./env";

const DAY = 24 * 60 * 60 * 1000;
/** Long enough for a game that went offline to deliver its best run later. */
export const TOKEN_LIFETIME = 30 * DAY;

/**
 * A run token is "season~id~start~signature". Being signed, it needs no database write until
 * the run is over, and most runs are never submitted.
 */
export async function issueRun(season: string, key: string, now: number): Promise<string> {
  const payload = [season, randomToken(12), now].join("~");
  return `${payload}~${await sign(payload, key)}`;
}

export async function readRun(token: string, key: string, now: number) {
  const parts = token.split("~");
  const [season, id, start, signature] = parts;
  if (parts.length !== 4 || !season || !id || !start || !signature
      || !sameText(signature, await sign([season, id, start].join("~"), key))) {
    throw new ApiError(403, "run_rejected");
  }
  const startedAt = Number(start);
  if (now - startedAt > TOKEN_LIFETIME) throw new ApiError(403, "run_expired");
  return { season, id, startedAt };
}
