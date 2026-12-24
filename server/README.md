# Undot server

The online leaderboard: a [Cloudflare Worker](https://developers.cloudflare.com/workers/) with a D1 (SQLite) database. The game works without it.

## Status

| Step | State |
|---|---|
| 1. API, database and tests | Done, runs locally |
| 2. Cloudflare account, databases, secrets and first deploy | Done. Test: https://undot-server-test.undot-server.workers.dev. Production: https://undot-server.undot-server.workers.dev |
| 3. Game: nickname, sending runs, standing on the game over screen | Done. The workflow writes the address of each site's server into its build |
| 4. Game: leaderboard screen | Done |
| 5. Release as v0.2.0 | Done when the pull request into `main` is merged |

## Decisions (2026-12-24)

| Decision | Why |
|---|---|
| Cloudflare Workers + D1 | Free plan is plenty (100,000 requests and 100,000 written rows a day) and it does not pause when idle, unlike Supabase |
| Same repository as the game | Both change together, in one pull request and one tag. Split it if it ever serves other games |
| Limits of a plausible run are Cloudflare secrets | The repository is public. Only made-up values live here, in the tests and in `.dev.vars.example` |
| One board per gameplay version ("season": 0.2, 0.3...) | Balance changes would make old records unfair. Old seasons stay readable |
| Phone and PC share the board, with an icon for the input used | Split it only if the mouse takes over the top |
| No login. A nickname, and a key kept on the device | Least friction. Clearing the site's data or changing devices means starting over |
| Nicknames may repeat: 3 to 12 of `A-Z 0-9 space - _` | Unique names would be lost with the key. The letters are the ones the game's font draws |
| The game shows who is right above the player, and by how much | The next target is what makes people try again |
| Separate databases for the test and stable sites | Testing does not pollute the real board |

**Cheating cannot be prevented**, since the game runs on the player's machine and its code is public. The server refuses the obvious: every run needs a signed token at least as old as the run, a token counts once, results must be plausible and sends are rate limited. Refusals never say which check failed. The rest is handled by hiding players by hand.

**Playing offline:** the game keeps one unused run token at hand, for 29 of its 30 days, and retries until the best run made offline gets through. If a token only arrives during or after a run, the game waits until it is older than the run.

**Privacy:** only the nickname, a random id and the runs are stored. Addresses are used for rate limiting and never saved. `DELETE /v1/players/me` erases everything about a player.

## API

Bodies are JSON. `key` is `Authorization: Bearer <key>`. Errors are `{ "error": code }`.

| Request | Key | Body | Answer |
|---|---|---|---|
| `POST /v1/players` | | `name` | `id`, `name`, `key` (shown only once) |
| `PATCH /v1/players/me` | Yes | `name` | `id`, `name` |
| `DELETE /v1/players/me` | Yes | | |
| `POST /v1/runs` | | `season` | `run`, the token |
| `POST /v1/scores` | Yes | `run`, `score`, `seconds`, `kills`, `input` (`touch`, `gamepad` or `mouse`) | `season`, `me`, `above` |
| `GET /v1/seasons/0.2` | Optional | | `season`, `top` (10 rows), `me`, `above` |

`me` and `above` are rows (`rank`, `name`, `score`, `seconds`, `input`) or null. Sending the same run again gives the same answer, so the game can safely retry. Installed games may be older than the server: keep accepting the current format, or add `/v2`.

## Running

Needs Node 24.

```
npm install
cp .dev.vars.example .dev.vars
npm run dev      # http://localhost:8787
npm run check
npm test
```

With the server running, check the game against it from the repository root:

```
godot --headless --path . -s res://tests/online.gd -- http://127.0.0.1:8787
```

It signs up three players, and the server takes five a minute from each address: wait a minute before running it again.

To play against it, put that address in `online/server` in `project.godot`, without committing it. Use `127.0.0.1`: on Windows, Godot may not reach `localhost`.

## First deploy

1. `npx wrangler login`
2. `npx wrangler d1 create undot-test` and `npx wrangler d1 create undot`, then put each `database_id` in `wrangler.jsonc`. The ids are not secret.
3. For each environment, `test` and `production`:
   ```
   npx wrangler secret put RUN_KEY --env test
   npx wrangler secret put LIMITS --env test
   npx wrangler d1 migrations apply DB --env test --remote
   npx wrangler deploy --env test
   ```
   `RUN_KEY` is a long random text, different in each environment. `LIMITS` has the format in `.dev.vars.example`, with values measured from real and simulated runs. Both can go in `.dev.vars.test` or `.dev.vars.production`, which git ignores, and be sent at once with `npx wrangler deploy --env test --secrets-file .dev.vars.test`. **Never commit them.** Keep a copy in a password manager, since Cloudflare does not show them again.

4. Put the address in `TEST_SERVER` or `STABLE_SERVER` in `.github/workflows/web.yml`, which writes it into the build.

Deploys are manual for now: CI only tests. After changing the server, run the last command again, and the migrations one if there are new files.

## Operating

- **New season:** add it to `SEASONS` in `wrangler.jsonc`. Keep the previous one for a while, since installed games take time to update.
- **Hide a cheater or an offensive name:** `npx wrangler d1 execute DB --env production --remote --command "UPDATE players SET hidden = 1 WHERE id = '...'"`.
- **Change a limit:** `npx wrangler secret put LIMITS --env production`. No deploy needed.
