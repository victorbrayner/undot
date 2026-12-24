import type { Env } from "./env";
import type { Player } from "./players";

interface Best {
  score: number;
  seconds: number;
  input: string;
  achieved_at: number;
}

export interface Row {
  rank: number;
  name: string;
  score: number;
  seconds: number;
  input: string;
}

/** Ahead of a given run: more points or, on a tie, the same points earlier. */
const AHEAD = `FROM bests JOIN players ON players.id = bests.player_id
  WHERE season = ?1 AND hidden = 0 AND player_id <> ?4
    AND (score > ?2 OR (score = ?2 AND (achieved_at < ?3 OR (achieved_at = ?3 AND player_id < ?4))))`;

export async function topRows(env: Env, season: string, limit: number): Promise<Row[]> {
  const { results } = await env.DB.prepare(
    `SELECT name, score, seconds, input FROM bests JOIN players ON players.id = bests.player_id
     WHERE season = ? AND hidden = 0 ORDER BY score DESC, achieved_at, player_id LIMIT ?`)
    .bind(season, limit).all<Omit<Row, "rank">>();
  return results.map((row, i) => ({ rank: i + 1, ...row }));
}

/** Where the player stands and who is right above, the one to beat next. */
export async function standing(env: Env, season: string, player: Player) {
  const best = await env.DB.prepare(
    "SELECT score, seconds, input, achieved_at FROM bests WHERE season = ? AND player_id = ?")
    .bind(season, player.id).first<Best>();
  if (!best) return { me: null, above: null };
  const spot = [season, best.score, best.achieved_at, player.id];
  const [count, next] = await env.DB.batch([
    env.DB.prepare(`SELECT COUNT(*) AS ahead ${AHEAD}`).bind(...spot),
    env.DB.prepare(`SELECT name, score, seconds, input ${AHEAD}
      ORDER BY score, achieved_at DESC, player_id DESC LIMIT 1`).bind(...spot),
  ]);
  const rank = (count!.results[0] as { ahead: number }).ahead + 1;
  const above = next!.results[0] as Omit<Row, "rank"> | undefined;
  const { achieved_at: _, ...mine } = best;
  return {
    me: { rank, name: player.name, ...mine } satisfies Row,
    above: above ? { rank: rank - 1, ...above } satisfies Row : null,
  };
}
