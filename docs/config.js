// Public HTTPS Worker with the verified D1 binding; local dev uses Wrangler.
export const LEADERBOARD_API = ['localhost','127.0.0.1'].includes(globalThis.location?.hostname)
  ? 'http://localhost:8787'
  : 'https://prisma-pour-leaderboard.engperini-prisma-pour.workers.dev';
