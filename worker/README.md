# Prisma Pour leaderboard Worker

This directory is the standalone Cloudflare Worker + D1 backend. It imports the game's canonical `../docs/logic.js` and `../docs/scoring.js`; build/deploy from this directory **inside the repository**, not from a copied `worker/` alone. No Cloudflare account or credentials are needed for local tests.

## Local verification (Node 26+)

```sh
cd worker
npm ci
npm test
npm run migrate:local
npm run dev -- --local --port 8787
# In another shell:
curl 'http://127.0.0.1:8787/v1/leaderboard?mode=casual'
```

`npm test` uses a real in-memory SQLite database (`node:sqlite`) with a small D1 API adapter and applies `migrations/0001_init.sql`. Wrangler's local D1 persists under ignored `.wrangler/`; `wrangler.toml` contains the production D1 ID, but local and remote data remain separate.

## Production deployment

Cloudflare account `5dfeafdfd51c63b0b0b198757c58cd87` contains D1 `prisma-pour-leaderboard` (`896a93df-56c9-4ead-ad54-e5f0e50817a6`). Migration `0001_init.sql` was applied remotely through the Cloudflare API and recorded in `d1_migrations`. A bundled version of `src/index.js` was uploaded with the `DB` binding, then verified at `https://prisma-pour-leaderboard.engperini-prisma-pour.workers.dev/v1/leaderboard?mode=casual`. A real test round was registered, completed, read back from D1 and removed; production rankings started empty. `docs/config.js` points the public frontend to this Worker.

For later changes, authenticate Wrangler against **this account** (`npx wrangler login` or a scoped CI token), then run `npm run migrate:remote` for any **new** migrations and `npx wrangler deploy`. Never reapply `0001_init.sql` manually. Test the HTTPS endpoint and GitHub Pages frontend after deploying. Do not commit credentials.

The current API limits payloads (32 KiB), events (500), active sessions (10 per owner), session lifetime (2 hours), and implausibly fast finishes. Add Cloudflare WAF/rate-limiting rules if abusive traffic appears; this Worker has no global IP rate limiter. Deploying it did **not** activate a paid subscription. On the Workers Free plan, exceeding D1 free limits causes requests to fail until reset, not an automatic upgrade.

Cloudflare references: [D1 bindings and Worker API](https://developers.cloudflare.com/d1/worker-api/d1-database/), [prepared statements](https://developers.cloudflare.com/d1/worker-api/prepared-statements/), [D1 migrations](https://developers.cloudflare.com/d1/platform/migrations/), [Wrangler configuration](https://developers.cloudflare.com/workers/wrangler/configuration/).

## HTTP contract

JSON POST `/v1/players` with `{ "name": "João", "installId": "<random UUID>" }` reserves a nickname permanently. Repeating the same name/installation is idempotent. Nicknames accept **2–24 letters (including accented letters), digits, spaces, underscores, or hyphens**, starting with a letter/digit; uniqueness is case-insensitive after NFKC normalization. An installation can reserve only one nickname. Persist the random UUID privately on the client; the database stores only its SHA-256 digest. A lost installation UUID cannot recover the nickname.

POST `/v1/start` with `{ "name", "installId", "mode": "casual" | "desafio", "level": 0 }` returns `{ "sessionId", "startAt" }`. Level is a **zero-based** index into the respective canonical board array.

POST `/v1/finish` with `{ "name", "installId", "sessionId", "events": [{"type":"move","from":0,"to":4},{"type":"undo"},{"type":"hint"}] }` returns `{ "score", "elapsedMs", "pours", "undos", "hints", "day" }` on a valid solved run. The Worker replays each move/undo and requires a solved board; its own clock supplies elapsed time and UTC finish date. A session can be claimed once. `pours` counts all performed moves, including later-undone ones. The client must report hint events; **a malicious client can omit hints or fabricate a plausible legal replay**. This backend is anti-accidental-cheating, not an authoritative simulation of human play.

GET `/v1/leaderboard?mode=casual|desafio` returns `{ "day": "YYYY-MM-DD", "daily": [{"name","score"}], "allTimeRecord": {"name","day","score"} | null }`. `daily` contains the top ten players by sum of their *best score per level today*, in UTC. `allTimeRecord` is the maximum daily aggregate over all dates for that mode, **not** a lifetime sum. Ties sort by earlier day and nickname. Client UI should render `name` with `textContent`, never HTML.

CORS grants `https://engperini.github.io`, `http://localhost[:port]`, and `http://127.0.0.1[:port]`; preflight advertises only the endpoint's method and `OPTIONS`, with `Content-Type` allowed. Server-side calls without an Origin remain possible. HTTP errors contain `{ "error": "..." }`.
