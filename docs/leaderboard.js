export function createLeaderboardClient({baseUrl,storage,fetchImpl=fetch,uuid=()=>crypto.randomUUID()}) {
  const root=baseUrl.replace(/\/$/,'');
  function identity() {
    const name=storage.getItem('prisma-player-name');
    const installId=storage.getItem('prisma-install-id');
    return name && installId ? {name,installId} : null;
  }
  async function request(path,body) {
    if (!root) throw new Error('Ranking global ainda não está conectado.');
    const result=await fetchImpl(root+path,body===undefined ? undefined : {
      method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body),
    });
    const data=await result.json();
    if (!result.ok) throw new Error(data.error || `HTTP ${result.status}`);
    return data;
  }
  return {
    identity,
    async register(name) {
      let installId=storage.getItem('prisma-install-id');
      if (!installId) { installId=uuid(); storage.setItem('prisma-install-id',installId); }
      const data=await request('/v1/players',{name,installId});
      storage.setItem('prisma-player-name',data.name);
      return data;
    },
    start(mode,level) {
      const person=identity();
      if (!person) throw new Error('Escolha primeiro um nome para o ranking.');
      return request('/v1/start',{...person,mode,level});
    },
    finish(sessionId,events) {
      const person=identity();
      if (!person) throw new Error('Nome não definido.');
      return request('/v1/finish',{...person,sessionId,events});
    },
    read(mode) { return request(`/v1/leaderboard?mode=${encodeURIComponent(mode)}`); },
  };
}
