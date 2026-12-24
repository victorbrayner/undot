import { ApiError } from "./env";

/** What an honest run can reach. The real values are a secret, so they are not in this repository. */
export interface Limits {
  maxSeconds: number;
  maxKillsPerSecond: number;
  maxPointsPerKill: number;
  /** Points allowed on top of the rate, for short lucky runs. */
  startPoints: number;
  maxPointsPerSecond: number;
}

const KEYS = [
  "maxSeconds", "maxKillsPerSecond", "maxPointsPerKill", "startPoints", "maxPointsPerSecond",
] as const;
/** Clocks and slow networks: a run may look slightly longer than its token is old. */
const SLACK_SECONDS = 5;

/** Throws when a limit is missing: better no board than one without checks. */
export function parseLimits(json: string): Limits {
  const limits = JSON.parse(json);
  for (const key of KEYS) {
    if (!(Number.isFinite(limits[key]) && limits[key] > 0)) throw new Error(`LIMITS lacks ${key}`);
  }
  return limits;
}

export interface Result {
  score: number;
  seconds: number;
  kills: number;
}

/** The answer never tells which limit was hit. */
export function checkResult(run: Result, tokenAgeMs: number, limits: Limits): void {
  const plausible = run.seconds <= tokenAgeMs / 1000 + SLACK_SECONDS
    && run.seconds <= limits.maxSeconds
    && run.kills <= limits.maxKillsPerSecond * (run.seconds + 1)
    && run.score <= limits.maxPointsPerKill * run.kills
    && run.score <= limits.startPoints + limits.maxPointsPerSecond * run.seconds;
  if (!plausible) throw new ApiError(403, "run_rejected");
}
