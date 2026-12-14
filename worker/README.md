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

`npm test` uses a real in-memory SQLite database (`node:sqlite`) with a small D1 API adapter and applies `migrations/0001_init.sql`. Wrangler's local D1 persists under ignored `.wrangler/`. The placeholder `database_id` works for **local** Wrangler execution but must be replaced for remote operations.

## Cloudflare setup (not performed here)

1. Authenticate Wrangler in your own environment (`npx wrangler login` or appropriate CI API token).
2. Create a D1 database: `npx wrangler d1 create prisma-pour-leaderboard`.
3. Copy the returned **actual** `database_id` into `wrangler.toml` (replace `REPLACE_WITH_D1_DATABASE_ID`). Do not use the placeholder for remote migrations/deployment.
4. Run `npm run migrate:remote`, then `npx wrangler deploy`. Configure the Pages frontend with the resulting Worker URL separately; this implementation does not modify `docs/`.
5. Add Cloudflare WAF/rate-limiting rules for registration and session creation; the code limits payloads (32 KiB), events (500), active sessions (10 per owner), session lifetime (2 hours), and implausibly fast finishes but is not a global IP rate limiter.

Cloudflare references: [D1 bindings and Worker API](https://developers.cloudflare.com/d1/worker-api/d1-database/), [prepared statements](https://developers.cloudflare.com/d1/worker-api/prepared-statements/), [D1 migrations](https://developers.cloudflare.com/d1/platform/migrations/), [Wrangler configuration](https://developers.cloudflare.com/workers/wrangler/configuration/).

## HTTP contract

JSON POST `/v1/players` with `{ "name": "João", "installId": "<random UUID>" }` reserves a nickname permanently. Repeating the same name/installation is idempotent. Nicknames accept **2–24 letters (including accented letters), digits, spaces, underscores, or hyphens**, starting with a letter/digit; uniqueness is case-insensitive after NFKC normalization. An installation can reserve only one nickname. Persist the random UUID privately on the client; the database stores only its SHA-256 digest. A lost installation UUID cannot recover the nickname.

POST `/v1/start` with `{ "name", "installId", "mode": "casual" | "desafio", "level": 0 }` returns `{ "sessionId", "startAt" }`. Level is a **zero-based** index into the respective canonical board array.

POST `/v1/finish` with `{ "name", "installId", "sessionId", "events": [{"type":"move","from":0,"to":4},{"type":"undo"},{"type":"hint"}] }` returns `{ "score", "elapsedMs", "pours", "undos", "hints", "day" }` on a valid solved run. The Worker replays each move/undo and requires a solved board; its own clock supplies elapsed time and UTC finish date. A session can be claimed once. `pours` counts all performed moves, including later-undone ones. The client must report hint events; **a malicious client can omit hints or fabricate a plausible legal replay**. This backend is anti-accidental-cheating, not an authoritative simulation of human play.

GET `/v1/leaderboard?mode=casual|desafio` returns `{ "day": "YYYY-MM-DD", "daily": [{"name","score"}], "allTimeRecord": {"name","day","score"} | null }`. `daily` contains the top ten players by sum of their *best score per level today*, in UTC. `allTimeRecord` is the maximum daily aggregate over all dates for that mode, **not** a lifetime sum. Ties sort by earlier day and nickname. Client UI should render `name` with `textContent`, never HTML.

CORS grants `https://engperini.github.io`, `http://localhost[:port]`, and `http://127.0.0.1[:port]`; preflight advertises only the endpoint's method and `OPTIONS`, with `Content-Type` allowed. Server-side calls without an Origin remain possible. HTTP errors contain `{ "error": "..." }`.
