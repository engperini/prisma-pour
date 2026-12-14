// Set the public HTTPS Worker URL after its D1 database has been deployed.
export const LEADERBOARD_API = ['localhost','127.0.0.1'].includes(globalThis.location?.hostname)
  ? 'http://localhost:8787'
  : '';
