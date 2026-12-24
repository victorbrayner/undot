export interface Env {
  DB: D1Database;
  WRITES: RateLimit;
  SIGNUPS: RateLimit;
  /** Comma separated gameplay versions that take scores, e.g. "0.2,0.3". */
  SEASONS: string;
  /** Secret. Signs run tokens. */
  RUN_KEY: string;
  /** Secret. JSON, see limits.ts. */
  LIMITS: string;
}

/** An answer other than success. The code is for the game, which translates it. */
export class ApiError extends Error {
  constructor(readonly status: number, readonly code: string) {
    super(code);
  }
}
